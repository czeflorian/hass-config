#!/bin/sh
# Creates a READ-ONLY rpcd login "homeassistant" for the ha-openwrt integration.
# Run ON THE ROUTER (OpenWrt 25.12+), from the directory containing
# homeassistant-acl.json:
#
#   scp -O openwrt/homeassistant-acl.json openwrt/setup-homeassistant-login.sh root@openwrt.lan:/tmp/
#   ssh root@openwrt.lan 'cd /tmp && sh setup-homeassistant-login.sh'
#
# It prints a generated password at the end; paste that into Home Assistant.
# Safe to re-run: it replaces an existing "homeassistant" login.
set -eu

ACL=/usr/share/rpcd/acl.d/homeassistant.json

# 1. rpcd file plugin (needed for DHCP lease / ARP / temperature reads)
if ! apk info -e rpcd-mod-file >/dev/null 2>&1; then
  apk update && apk add rpcd-mod-file
fi

# 2. Install the read-only ACL
cp homeassistant-acl.json "$ACL"
chmod 644 "$ACL"

# 3. Remove an old homeassistant login, then add a fresh one (read group only)
while i=$(uci show rpcd | grep -m1 "username='homeassistant'" | sed -n 's/^rpcd\.\(@login\[[0-9]*\]\|[^.]*\)\.username=.*/\1/p') && [ -n "$i" ]; do
  uci delete "rpcd.$i"
done
# Busybox has no base64 on a stock image — tr + /dev/urandom only.
PASS=$(tr -dc 'A-Za-z0-9' </dev/urandom | head -c 24)
if [ "${#PASS}" -ne 24 ]; then
  echo "ERROR: could not generate a password; nothing changed." >&2
  exit 1
fi
uci add rpcd login >/dev/null
uci set rpcd.@login[-1].username='homeassistant'
uci set rpcd.@login[-1].password="$(uhttpd -m "$PASS")"
uci add_list rpcd.@login[-1].read='homeassistant'
uci commit rpcd

# 4. Keep the ACL across firmware upgrades
grep -qxF "$ACL" /etc/sysupgrade.conf || echo "$ACL" >> /etc/sysupgrade.conf

# 5. Reload (briefly logs LuCI sessions out)
/etc/init.d/rpcd restart

echo
echo "Done. Home Assistant login:"
echo "  username: homeassistant"
echo "  password: $PASS"
