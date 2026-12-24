#!/bin/bash
#
# Замена двух строк DNS после "if dns == 1 then" в kresd.conf
# и перезапуск kresd@1, kresd@2, kresd@3
#
# chmod +x set-antizapret-dns.sh && ./set-antizapret-dns.sh
# ./set-antizapret-dns.sh '		-- comment' '		return policy.FORWARD({...})'
#
set -e
export LC_ALL=C

KRESD_CONF="${KRESD_CONF:-/etc/knot-resolver/kresd.conf}"

# Новые строки для AntiZapret VPN DNS (dns == 1)
NEW_LINE1=$'\t\t-- RTComm + BI.ZONE + TransTeleCom'
NEW_LINE2=$'\t\treturn policy.FORWARD({\'81.176.226.240\', \'81.177.25.15\', \'185.191.32.7\', \'185.191.32.8\', \'217.150.34.129\', \'217.150.35.129\'})'

if (( $# == 2 )); then
	NEW_LINE1="$1"
	NEW_LINE2="$2"
elif (( $# != 0 )); then
	echo "Usage: $0 [line1 line2]"
	exit 2
fi

# Сохраняем отступы как в kresd.conf, если их не передали
if [[ "$NEW_LINE1" != [$'\t ']* ]]; then
	NEW_LINE1=$'\t\t'"$NEW_LINE1"
fi
if [[ "$NEW_LINE2" != [$'\t ']* ]]; then
	NEW_LINE2=$'\t\t'"$NEW_LINE2"
fi

if [[ ! -f "$KRESD_CONF" ]]; then
	echo "File not found: $KRESD_CONF"
	exit 1
fi

if [[ "$(id -u)" -ne 0 && -z "${KRESD_SKIP_RESTART:-}" ]]; then
	echo 'Run as root'
	exit 1
fi

TMP_CONF="$(mktemp)"
trap 'rm -f "$TMP_CONF"' EXIT

awk -v line1="$NEW_LINE1" -v line2="$NEW_LINE2" '
	BEGIN { found = 0; skip = 0 }
	{
		sub(/\r$/, "")
	}
	skip > 0 {
		skip--
		next
	}
	$0 ~ /^[[:space:]]*if dns == 1 then[[:space:]]*$/ {
		print
		print line1
		print line2
		found++
		skip = 2
		next
	}
	{ print }
	END {
		if (found != 1) {
			exit 3
		}
	}
' "$KRESD_CONF" > "$TMP_CONF" || {
	echo "Could not replace 2 lines after 'if dns == 1 then' in $KRESD_CONF"
	exit 3
}

cp -a "$KRESD_CONF" "${KRESD_CONF}.bak"
cat "$TMP_CONF" > "$KRESD_CONF"

echo "Updated $KRESD_CONF"
echo "$NEW_LINE1"
echo "$NEW_LINE2"

if [[ -n "${KRESD_SKIP_RESTART:-}" ]]; then
	exit 0
fi

systemctl restart kresd@1 kresd@2 kresd@3
systemctl --no-pager --full status kresd@1 kresd@2 kresd@3

exit 0
