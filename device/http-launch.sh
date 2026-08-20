#!/bin/sh
# Socket-activated (Accept=yes) handler for the sidebar Android button.
# GET /launch -> start the android-app takeover unit; anything else -> 204.
# The launch MUST be synchronous: a backgrounded child stays in this
# oneshot service's cgroup and is killed the moment the handler exits.
# appload-launch.sh only does a fast systemd-run (separate unit) and returns.
IFS= read -r req || req=""
echo "request: $req" >&2
case "$req" in
  *"GET /launch"*)
    printf 'HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok'
    /home/root/xovi/exthome/appload/android/appload-launch.sh >&2 2>&1
    ;;
  *)
    printf 'HTTP/1.1 204 No Content\r\nConnection: close\r\n\r\n'
    ;;
esac
exit 0
