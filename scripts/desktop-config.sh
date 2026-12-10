#!/usr/bin/with-contenv bash
set -euo pipefail

chmod 777 /downloads

defaults_dir=/defaults/xfce
profile_dir=/config/.config/xfce4/xfconf/xfce-perchannel-xml

apply_desktop_settings() {
    local panel_file=$1
    local wm_file=$2

    sed -i -E \
        -e '/<property name="icon-size" type="uint"/s/value="[0-9]+"/value="48"/' \
        -e '/<property name="size" type="uint"/s/value="[0-9]+"/value="64"/' \
        "$panel_file"
    sed -i -E \
        -e '/<property name="theme" type="string"/s/value="[^"]*"/value="Coccoc-Large"/' \
        -e '/<property name="button_layout" type="string"/s/value="[^"]*"/value="CHM|O"/' \
        "$wm_file"

    if ! grep -q '<property name="icon-size" type="uint" value="48"/>' "$panel_file" ||
        ! grep -q '<property name="size" type="uint" value="64"/>' "$panel_file" ||
        ! grep -q '<property name="theme" type="string" value="Coccoc-Large"/>' "$wm_file" ||
        ! grep -q '<property name="button_layout" type="string" value="CHM|O"/>' "$wm_file"; then
        echo "[desktop-config] Failed to apply the managed XFCE settings." >&2
        return 1
    fi
}

apply_desktop_settings \
    "$defaults_dir/xfce4-panel.xml" \
    "$defaults_dir/xfwm4.xml"

if [[ -d "$profile_dir" ]]; then
    for config_file in xfce4-panel.xml xfwm4.xml; do
        if [[ ! -e "$profile_dir/$config_file" ]]; then
            cp "$defaults_dir/$config_file" "$profile_dir/$config_file"
        fi
    done

    apply_desktop_settings \
        "$profile_dir/xfce4-panel.xml" \
        "$profile_dir/xfwm4.xml"
    chown abc:abc \
        "$profile_dir/xfce4-panel.xml" \
        "$profile_dir/xfwm4.xml"
fi

browser_profile=/config/.config/coccoc-browser
singleton_lock=$browser_profile/SingletonLock

if [[ -L "$singleton_lock" ]]; then
    lock_target=$(readlink "$singleton_lock")
    lock_pid=${lock_target##*-}

    if [[ "$lock_pid" =~ ^[0-9]+$ ]]; then
        lock_process=/proc/$lock_pid/cmdline
        lock_command_line=
        if [[ -r "$lock_process" ]]; then
            lock_command_line=$(tr '\0' ' ' < "$lock_process")
        fi

        if [[ "$lock_command_line" != *"/opt/coccoc/browser/browser"* ]]; then
            rm -f \
                "$browser_profile/SingletonLock" \
                "$browser_profile/SingletonCookie" \
                "$browser_profile/SingletonSocket"
            echo "[desktop-config] Removed stale Coccoc browser profile locks."
        fi
    fi
fi
