#!/usr/bin/env bash
# Put Magisk root back after a LineageOS update, on a phone without A/B slots.
#
# A LineageOS update replaces the boot partition, so Magisk is gone after it.
# This script patches the new boot.img with Magisk and flashes it, the same way
# the Magisk app does ("Select and patch a file"), but driven from the laptop.
# It runs Magisk's own boot_patch.sh on the phone as the adb shell user, so it
# works without root.
#
# Usage:
#   lineage-reroot.sh <boot.img> <Magisk.apk> [--patch-only]
#
#   <boot.img>    boot.img of the build now installed on the phone. Download it
#                 from https://download.lineageos.org/devices/<device>/builds
#                 (the script prints the exact link if it doesn't match).
#   <Magisk.apk>  the Magisk APK, the same version as the Magisk app on the phone.
#   --patch-only  patch and save the image, but don't reboot or flash.
#   FORCE=1       patch even if root already works (for testing with --patch-only).
#
# Before running: USB or wireless debugging on, and the phone unlocked.
#
# Safety checks, all before anything is written to the phone:
#   - exactly one adb device, and its codename is DEVICE
#   - boot.img's SHA256 matches the official LineageOS API for the build
#     installed on the phone (same build time), so a wrong or corrupted image
#     is never flashed
#   - the APK's Magisk version matches the Magisk app installed on the phone
#   - the patched image starts with the Android boot image magic
#   - in fastboot, the product is DEVICE, and you confirm before flashing
#
# Undo: flash the unpatched boot.img the same way (fastboot flash boot boot.img).
set -euo pipefail

DEVICE="${DEVICE:-ginkgo}"
OUT_DIR="${OUT_DIR:-$HOME/lineageos-$DEVICE/reroot}"
API="https://download.lineageos.org/api/v2/devices/$DEVICE/builds"
PHONE_TMP="/data/local/tmp/reroot"

# Magisk patch settings. These are what the Magisk app chose on a ginkgo
# (read from the .backup/.magisk config inside an app-patched image).
# PREINITDEVICE is a partition name; it's read from the phone when empty.
export KEEPVERITY="${KEEPVERITY:-true}"
export KEEPFORCEENCRYPT="${KEEPFORCEENCRYPT:-true}"
export RECOVERYMODE="${RECOVERYMODE:-false}"
export PATCHVBMETAFLAG="${PATCHVBMETAFLAG:-false}"
export LEGACYSAR="${LEGACYSAR:-false}"
PREINITDEVICE="${PREINITDEVICE:-}"

die() { echo "error: $*" >&2; exit 1; }
step() { echo; echo "==> $*"; }

[[ $# -ge 2 ]] || { sed -n '2,33p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
BOOT_IMG="$(realpath "$1")"
MAGISK_APK="$(realpath "$2")"
PATCH_ONLY=false
[[ "${3:-}" == "--patch-only" ]] && PATCH_ONLY=true

[[ -f "$BOOT_IMG" ]] || die "$BOOT_IMG not found"
[[ -f "$MAGISK_APK" ]] || die "$MAGISK_APK not found"
for tool in adb fastboot curl python3 sha256sum unzip; do
    command -v "$tool" >/dev/null || die "$tool is not installed or not in PATH"
done

ash() { adb shell "$@" | tr -d '\r'; }

step "Checking the phone"
mapfile -t devices < <(adb devices | awk 'NR > 1 && $2 == "device" {print $1}')
[[ ${#devices[@]} -eq 1 ]] || die "need exactly one adb device, found ${#devices[@]} (adb devices)"
export ANDROID_SERIAL="${devices[0]}"
codename="$(ash getprop ro.product.device)"
[[ "$codename" == "$DEVICE" ]] || die "phone is '$codename', expected '$DEVICE' (set DEVICE=...)"
build_utc="$(ash getprop ro.build.date.utc)"
version="$(ash getprop ro.lineage.version)"
echo "phone: $ANDROID_SERIAL, $codename, LineageOS $version"

if [[ -z "${FORCE:-}" && "$(ash 'su -c id 2>/dev/null' || true)" == uid=0* ]]; then
    echo "Root already works on this phone, so the boot image is already patched."
    echo "Nothing to do. (FORCE=1 patches anyway, e.g. to test with --patch-only.)"
    exit 0
fi

step "Checking boot.img against the official LineageOS build list"
api_json="$(curl -fsS --max-time 30 "$API")" || die "could not reach $API"
match="$(python3 -I - "$build_utc" "$api_json" <<'PY'
import json, sys
utc, builds = int(sys.argv[1]), json.loads(sys.argv[2])
for b in builds:
    if int(b["datetime"]) == utc:
        f = next(f for f in b["files"] if f["filename"] == "boot.img")
        print(f["sha256"], b["date"], f.get("url", ""))
        break
PY
)"
[[ -n "$match" ]] || die "the installed build ($version) is no longer in the API list; \
LineageOS keeps only the last few builds, so update the phone first"
read -r want_sha build_date boot_url <<<"$match"
have_sha="$(sha256sum "$BOOT_IMG" | cut -d' ' -f1)"
if [[ "$have_sha" != "$want_sha" ]]; then
    die "boot.img doesn't match the installed build ($build_date).
  expected $want_sha
  got      $have_sha
  download the right one: ${boot_url:-https://download.lineageos.org/devices/$DEVICE/builds}"
fi
echo "boot.img is the official one for the $build_date build"

step "Checking the Magisk version"
apk_ver="$(unzip -p "$MAGISK_APK" assets/util_functions.sh | sed -n "s/^MAGISK_VER_CODE=//p")"
[[ -n "$apk_ver" ]] || die "$MAGISK_APK doesn't look like a Magisk APK"
app_ver="$(ash dumpsys package com.topjohnwu.magisk | sed -n 's/.*versionCode=\([0-9]*\).*/\1/p' | head -1)"
[[ -n "$app_ver" ]] || die "the Magisk app isn't installed on the phone"
[[ "$apk_ver" == "$app_ver" ]] || die "APK is Magisk $apk_ver but the phone has $app_ver; use the same version"
echo "Magisk $apk_ver on both"

step "Patching on the phone"
work="$(mktemp -d)"
trap 'rm -rf "$work"; adb shell rm -rf "$PHONE_TMP" >/dev/null 2>&1 || true' EXIT
unzip -q "$MAGISK_APK" assets/boot_patch.sh assets/util_functions.sh \
    lib/arm64-v8a/libmagisk.so lib/arm64-v8a/libmagiskboot.so \
    lib/arm64-v8a/libmagiskinit.so lib/arm64-v8a/libinit-ld.so -d "$work"
stage="$work/stage"
mkdir "$stage"
cp "$work/assets/boot_patch.sh" "$work/assets/util_functions.sh" "$stage/"
cp "$work/lib/arm64-v8a/libmagisk.so" "$stage/magisk"
cp "$work/lib/arm64-v8a/libmagiskboot.so" "$stage/magiskboot"
cp "$work/lib/arm64-v8a/libmagiskinit.so" "$stage/magiskinit"
cp "$work/lib/arm64-v8a/libinit-ld.so" "$stage/init-ld"
cp "$BOOT_IMG" "$stage/boot.img"

adb shell rm -rf "$PHONE_TMP"
adb push "$stage/." "$PHONE_TMP/" >/dev/null
adb shell chmod 755 "$PHONE_TMP"/magisk "$PHONE_TMP"/magiskboot "$PHONE_TMP"/magiskinit "$PHONE_TMP"/init-ld

if [[ -z "$PREINITDEVICE" ]]; then
    PREINITDEVICE="$(ash "cd $PHONE_TMP && ./magisk --preinit-device 2>/dev/null" || true)"
fi
[[ -n "$PREINITDEVICE" ]] || die "couldn't read the pre-init partition from the phone; \
set PREINITDEVICE=... (on the author's ginkgo it was mmcblk0p82)"
echo "pre-init partition: $PREINITDEVICE"

adb shell "cd $PHONE_TMP && KEEPVERITY=$KEEPVERITY KEEPFORCEENCRYPT=$KEEPFORCEENCRYPT \
RECOVERYMODE=$RECOVERYMODE PATCHVBMETAFLAG=$PATCHVBMETAFLAG LEGACYSAR=$LEGACYSAR \
PREINITDEVICE=$PREINITDEVICE sh ./boot_patch.sh boot.img" \
    || die "boot_patch.sh failed (output above)"

mkdir -p "$OUT_DIR"
patched="$OUT_DIR/magisk_patched-$apk_ver-$build_date.img"
adb pull "$PHONE_TMP/new-boot.img" "$patched" >/dev/null
[[ "$(head -c 8 "$patched")" == "ANDROID!" ]] || die "the patched image doesn't look like a boot image"
echo "patched image: $patched"

if $PATCH_ONLY; then
    echo; echo "--patch-only: stopping here. To flash it yourself:"
    echo "  adb reboot bootloader && fastboot flash boot '$patched' && fastboot reboot"
    exit 0
fi

step "Flashing"
read -r -p "Reboot the phone to fastboot and flash the patched boot image? [y/N] " answer
[[ "$answer" == [yY] ]] || { echo "Not flashed. The image is saved above."; exit 0; }

adb reboot bootloader
echo "waiting for fastboot..."
for _ in $(seq 60); do
    fastboot devices | grep -q . && break
    sleep 1
done
fastboot devices | grep -q . || die "phone didn't show up in fastboot after 60 s"
product="$(fastboot getvar product 2>&1 | sed -n 's/^product: *//p')"
[[ "$product" == "$DEVICE" ]] || die "fastboot reports product '$product', expected '$DEVICE'; not flashing"
fastboot flash boot "$patched"
fastboot reboot

echo
echo "Done. When the phone has started, open Magisk: it should show"
echo "Installed: $apk_ver. Modules and the DenyList are kept."
