export XDG_RUNTIME_DIR=/run/user/0 WAYLAND_DISPLAY=wayland-0
S() { waydroid shell -u 2000 -g 2000 -- sh -c "$1"; }
R() { waydroid shell -- sh -c "$1"; }
# system-wide: light theme, zero animation, no error dialogs
S 'settings put secure ui_night_mode 1; cmd uimode night no'
S 'settings put global window_animation_scale 0'
S 'settings put global transition_animation_scale 0'
S 'settings put global animator_duration_scale 0'
S 'settings put global hide_error_dialogs 1'
S 'settings put system screen_off_timeout 2147483647'
S 'settings put secure accessibility_display_daltonizer_enabled 1; settings put secure accessibility_display_daltonizer 0'  # grayscale sim off; placeholder
# force light for all apps that honor it
R 'cmd uimode night no' 2>/dev/null
# make KISS the home/default launcher
R 'cmd package set-home-activity fr.neamar.kiss/fr.neamar.kiss.MainActivity' 2>/dev/null
R 'pm disable-user --user 0 com.android.launcher3' 2>/dev/null
# KISS preferences (white e-ink look): write its shared_prefs
KP=/data/data/fr.neamar.kiss/shared_prefs
R "mkdir -p $KP"
cat > /tmp/kiss_prefs.xml <<'XML'
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <boolean name="notification-bar-color" value="true" />
    <string name="notification-bar-color-value">#FFFFFFFF</string>
    <string name="theme">white</string>
    <boolean name="black-notification-icons" value="true" />
    <boolean name="pref-hide-search-bar-hint" value="true" />
    <boolean name="history-hide" value="true" />
    <boolean name="icons-hide" value="true" />
    <boolean name="pref-hide-icon-labels" value="false" />
    <string name="number-of-display-elements">15</string>
    <boolean name="enable-favorites-bar" value="true" />
    <boolean name="transparent-search" value="false" />
    <string name="search-bar-gravity">top</string>
    <boolean name="animation-enabled" value="false" />
</map>
XML
R "cat > $KP/fr.neamar.kiss_preferences.xml" < /tmp/kiss_prefs.xml
R "chmod 660 $KP/fr.neamar.kiss_preferences.xml; chown \$(stat -c %u:%g /data/data/fr.neamar.kiss) $KP/fr.neamar.kiss_preferences.xml 2>/dev/null || true"
echo "=== result:"
S 'settings get global animator_duration_scale; cmd package resolve-activity -c android.intent.category.HOME 2>/dev/null | grep -E "packageName|name="'
