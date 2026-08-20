#!/bin/sh
# AppLoad entry point. AppLoad runs this inside xochitl's world, which is
# about to be stopped - detach the real launch into a transient systemd unit
# (PID-1-owned, survives xochitl) and exit immediately.
HERE=$(cd "$(dirname "$0")" && pwd)
systemctl is-active --quiet android-app && exit 0
# ExecStopPost runs even if the unit is SIGKILLed or OOM-killed, so the
# tablet never stays UI-less.
systemd-run --unit=android-app --collect \
    --property="ExecStopPost=-/bin/sh -c 'sleep 3; systemctl start xochitl'" \
    /bin/sh "$HERE/android-takeover.sh" \
  || systemd-run --unit=android-app --collect /bin/sh "$HERE/android-takeover.sh"
exit 0
