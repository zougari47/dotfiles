#!/usr/bin/env bash
# Put Magisk root back after a LineageOS update, on a phone without A/B slots.
#
# A LineageOS update replaces the boot partition, so Magisk is gone after it.
# This script does the checking, copying and flashing; the patching itself is
# done by you in the Magisk app (Install > Select and patch a file), the normal
# way.
#
# Usage:
#   lineage-reroot.sh <boot.img>
#
#   <boot.img>  boot.img of the build now installed on the phone. Download it
#               from https://download.lineageos.org/devices/<device>/builds
#               (the script prints the exact link if it doesn't match).
#   FORCE=1     run even if root already works (to test the steps).
#
# Before running: USB or wireless debugging on, and the phone unlocked.
#
# What it does:
#   1. Checks there is exactly one adb device and its codename is DEVICE.
#   2. Checks boot.img's SHA256 against the official LineageOS API for the
#      build installed on the phone (same build time), so a wrong or corrupted
#      image is never flashed.
#   3. Copies boot.img to the phone's Download folder.
#   4. Waits while you patch it in the Magisk app.
#   5. Copies the patched image back, checks it, and removes both files from
#      the phone.
#   6. Asks y/N, reboots to fastboot, checks the product is DEVICE, flashes.
#
# Undo: flash the unpatched boot.img the same way (fastboot flash boot boot.img).
set -euo pipefail

DEVICE="${DEVICE:-ginkgo}"
OUT_DIR="${OUT_DIR:-$HOME/lineageos-$DEVICE/reroot}"
API="https://download.lineageos.org/api/v2/devices/$DEVICE/builds"
PHONE_DL="/sdcard/Download"
WAIT_MINUTES=10

die() { echo "error: $*" >&2; exit 1; }
step() { echo; echo "==> $*"; }

[[ $# -eq 1 ]] || { sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
BOOT_IMG="$(realpath "$1")"
[[ -f "$BOOT_IMG" ]] || die "$BOOT_IMG not found"
for tool in adb fastboot curl python3 sha256sum cmp; do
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
ash pm path com.topjohnwu.magisk | grep -q . || die "the Magisk app isn't installed on the phone"

if [[ -z "${FORCE:-}" && "$(ash 'su -c id 2>/dev/null' || true)" == uid=0* ]]; then
    echo "Root already works on this phone, so the boot image is already patched."
    echo "Nothing to do."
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

step "Copying boot.img to the phone"
phone_boot="$PHONE_DL/boot-$build_date.img"
before="$(ash "ls $PHONE_DL/magisk_patched-*.img 2>/dev/null" || true)"
adb push "$BOOT_IMG" "$phone_boot" >/dev/null
echo "copied to $phone_boot"

cat <<EOF

Now on the phone:
  1. Open Magisk, tap Install (next to Magisk at the top).
  2. Choose "Select and patch a file", pick Download/boot-$build_date.img.
  3. Tap Let's go and wait for "All done!".

Waiting for the patched image (up to $WAIT_MINUTES minutes)...
EOF

new=""
for _ in $(seq $((WAIT_MINUTES * 30))); do
    now="$(ash "ls $PHONE_DL/magisk_patched-*.img 2>/dev/null" || true)"
    new="$(comm -13 <(sort <<<"$before") <(sort <<<"$now") | head -1)"
    [[ -n "$new" ]] && break
    sleep 2
done
[[ -n "$new" ]] || die "no new magisk_patched-*.img appeared in $PHONE_DL"

# Wait until Magisk has finished writing it (size stops changing).
size=""
while :; do
    sleep 2
    s="$(ash stat -c %s "$new")"
    [[ "$s" == "$size" && "$s" -gt 0 ]] && break
    size="$s"
done
echo "found $new"

step "Copying the patched image back"
mkdir -p "$OUT_DIR"
patched="$OUT_DIR/$(basename "$new" .img)-$build_date.img"
adb pull "$new" "$patched" >/dev/null
[[ "$(head -c 8 "$patched")" == "ANDROID!" ]] || die "the patched image doesn't look like a boot image"
cmp -s "$patched" "$BOOT_IMG" && die "the patched image is identical to boot.img; Magisk didn't patch it"
adb shell rm -f "$phone_boot" "$new"
echo "saved $patched (removed both files from the phone)"

step "Flashing"
read -r -p "Reboot the phone to fastboot and flash the patched boot image? [y/N] " answer
if [[ "$answer" != [yY] ]]; then
    echo "Not flashed. To flash it later:"
    echo "  adb reboot bootloader && fastboot flash boot '$patched' && fastboot reboot"
    exit 0
fi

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
echo "Done. When the phone has started, open Magisk: it should show Magisk as"
echo "installed again. Modules and the DenyList are kept."
