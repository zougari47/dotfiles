#!/system/bin/sh
# dnslock: keep the phone's Private DNS on AdGuard Family (blocks adult sites)
# and block VPNs, so a VPN can't get around it.
#
# Lives on the phone at /data/adb/service.d/dnslock.sh. Magisk runs every
# script in that folder as root at boot. Every 60 s it sets Private DNS back
# to AdGuard Family if it was changed in Settings, and makes sure the VPN
# block rule is there. Only the laptop can turn it off: set Magisk >
# Settings > Superuser access to "ADB only" so no app on the phone gets root.
#
# The off switch is an empty file: if /data/adb/dnslock-off exists, the loop
# stops fixing DNS and removes the VPN block.
#
# Install (from the laptop, phone connected with adb):
#   adb push android/dnslock.sh /data/local/tmp/
#   adb shell "su -c 'cp /data/local/tmp/dnslock.sh /data/adb/service.d/ && chmod 755 /data/adb/service.d/dnslock.sh && rm /data/local/tmp/dnslock.sh'"
#   adb reboot
#
# Check (a minute after the phone has started):
#   adb shell settings get global private_dns_specifier   -> family.adguard-dns.com
#   adb shell settings get global private_dns_mode        -> hostname
#   adb shell "su -c 'iptables -S OUTPUT | grep tun'"     -> -A OUTPUT -o tun+ -j REJECT
#
# Turn off:      adb shell "su -c 'touch /data/adb/dnslock-off && settings put global private_dns_mode opportunistic'"
# Turn back on:  adb shell "su -c 'rm /data/adb/dnslock-off'"   (both apply within a minute)
# (Quote the whole su command like this: otherwise the phone's shell runs
# everything after && as the normal user instead of root.)
# Remove:        adb shell "su -c 'rm /data/adb/service.d/dnslock.sh'"   then reboot
#
# Known gaps: a change in Settings works for up to 60 s; Chrome's own
# "Secure DNS" setting, Tor Browser or other apps with a built-in proxy, or a
# root app on the phone can get around it.

HOST=family.adguard-dns.com
OFF=/data/adb/dnslock-off

# Block all traffic going out through a VPN (VPN apps use tun interfaces),
# so a VPN connects but nothing gets through it.
vpn_block() {
    for ipt in iptables ip6tables; do
        $ipt -w -C OUTPUT -o tun+ -j REJECT 2>/dev/null ||
            $ipt -w -I OUTPUT 1 -o tun+ -j REJECT
    done
}

vpn_unblock() {
    for ipt in iptables ip6tables; do
        while $ipt -w -D OUTPUT -o tun+ -j REJECT 2>/dev/null; do :; done
    done
}

(
    until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 5; done
    while :; do
        if [ -f "$OFF" ]; then
            vpn_unblock
        else
            [ "$(settings get global private_dns_specifier)" = "$HOST" ] ||
                settings put global private_dns_specifier "$HOST"
            [ "$(settings get global private_dns_mode)" = hostname ] ||
                settings put global private_dns_mode hostname
            vpn_block
        fi
        sleep 60
    done
) &
