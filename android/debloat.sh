#!/bin/bash
# Disable Google/AOSP extras not needed for a reader+Play-Store setup.
# Frees RAM on the 2 GB device. Reversible: `pm enable-user --user 0 <pkg>`.
# Keep: gms, gsf, vending (Play Store), webview, tts, calendar/contacts sync.
export XDG_RUNTIME_DIR=/run/user/0 WAYLAND_DISPLAY=wayland-0
D() { waydroid shell -- pm disable-user --user 0 "$1" 2>/dev/null && echo "disabled $1"; }
for p in \
  com.google.android.apps.messaging com.google.android.apps.photos \
  com.google.android.apps.maps com.google.android.googlequicksearchbox \
  com.google.android.apps.turbo com.google.android.partnersetup \
  com.google.android.configupdater com.google.android.apps.wellbeing \
  com.google.android.deskclock com.android.deskclock \
  com.android.camera2 com.android.gallery3d com.android.egg \
  com.android.dreams.basic com.android.dreams.phototable \
  com.android.bips com.android.printspooler com.android.wallpaper.livepicker \
  com.google.android.apps.docs ; do D "$p"; done
echo "debloat done"
