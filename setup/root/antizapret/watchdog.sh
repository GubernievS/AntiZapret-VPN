#!/bin/bash

echo "Starting watchdog..."

STARTED=
for WARP_INTERFACE in $(wg show interfaces 2>/dev/null); do
	[[ "$WARP_INTERFACE" == *warp* ]] || continue
	echo "Watching $WARP_INTERFACE"
	STARTED=1
	(
		while true; do
			if ! ping -I "$WARP_INTERFACE" -c 5 -i 1 -W 1 1.1.1.1 &>/dev/null; then
				echo "Restarting $WARP_INTERFACE..."
				wg-quick down "$WARP_INTERFACE" 2>/dev/null && wg-quick up "$WARP_INTERFACE" 2>/dev/null
				echo "Restarted $WARP_INTERFACE"
			fi
			sleep 2
		done
	) &
done

if [[ -z "$STARTED" ]]; then
	echo "Watchdog not started - no WARP interfaces"
	exit 0
fi

echo "Started watchdog"
exit 0
