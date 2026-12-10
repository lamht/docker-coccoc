#!/usr/bin/with-contenv bash
set -euo pipefail

chmod 777 /downloads

defaults_dir=/defaults/xfce
profile_dir=/config/.config/xfce4/xfconf/xfce-perchannel-xml

apply_desktop_settings() {
    local panel_file=$1
    local wm_file=$2
    local desktop_file=$3
    local xsettings_file=$4

    sed -i -E \
        -e '/<property name="theme" type="string"/s/value="[^"]*"/value="Default-xhdpi"/' \
        -e '/<property name="button_layout" type="string"/s/value="[^"]*"/value="O|HMC"/' \
        "$wm_file"
    sed -i -E \
        -e '/<property name="ThemeName" type="string"/s/value="[^"]*"/value="Adwaita-dark"/' \
        -e '/<property name="IconThemeName" type="string"/s/value="[^"]*"/value="Adwaita"/' \
        -e '/<property name="FontName" type="string"/s/value="[^"]*"/value="Sans 14"/' \
        "$xsettings_file"
    sed -i -E \
        -e '/<property name="last-image" type="string"/s|value="[^"]*"|value="/usr/share/backgrounds/mint-layout.svg"|' \
        "$desktop_file"

    if ! grep -Fq '<property name="position" type="string" value="p=6;x=0;y=0"/>' "$panel_file" ||
        ! grep -Fq '<property name="position" type="string" value="p=10;x=0;y=0"/>' "$panel_file" ||
        ! grep -Fq '<property name="icon-size" type="uint" value="32"/>' "$panel_file" ||
        ! grep -Fq '<property name="size" type="uint" value="48"/>' "$panel_file" ||
        ! grep -Fq '<property name="plugin-1" type="string" value="applicationsmenu">' "$panel_file" ||
        ! grep -Fq '<property name="plugin-5" type="string" value="tasklist"/>' "$panel_file" ||
        ! grep -Fq '<property name="theme" type="string" value="Default-xhdpi"/>' "$wm_file" ||
        ! grep -Fq '<property name="button_layout" type="string" value="O|HMC"/>' "$wm_file" ||
        ! grep -Fq '<property name="ThemeName" type="string" value="Adwaita-dark"/>' "$xsettings_file" ||
        ! grep -Fq '<property name="IconThemeName" type="string" value="Adwaita"/>' "$xsettings_file" ||
        ! grep -Fq '<property name="FontName" type="string" value="Sans 14"/>' "$xsettings_file" ||
        ! grep -Fq 'value="/usr/share/backgrounds/mint-layout.svg"' "$desktop_file"; then
        echo "[desktop-config] Failed to apply the managed XFCE settings." >&2
        return 1
    fi
}

apply_desktop_settings \
    "$defaults_dir/xfce4-panel.xml" \
    "$defaults_dir/xfwm4.xml" \
    "$defaults_dir/xfce4-desktop.xml" \
    "$defaults_dir/xsettings.xml"

if [[ -d "$profile_dir" ]]; then
    for config_file in xfce4-panel.xml xfwm4.xml xfce4-desktop.xml xsettings.xml; do
        if [[ ! -e "$profile_dir/$config_file" ]]; then
            cp "$defaults_dir/$config_file" "$profile_dir/$config_file"
        fi
    done

    cp "$defaults_dir/xfce4-panel.xml" "$profile_dir/xfce4-panel.xml"
    apply_desktop_settings \
        "$profile_dir/xfce4-panel.xml" \
        "$profile_dir/xfwm4.xml" \
        "$profile_dir/xfce4-desktop.xml" \
        "$profile_dir/xsettings.xml"
    chown abc:abc \
        "$profile_dir/xfce4-panel.xml" \
        "$profile_dir/xfwm4.xml" \
        "$profile_dir/xfce4-desktop.xml" \
        "$profile_dir/xsettings.xml"

    gtk_config_dir=/config/.config/gtk-3.0
    gtk_css_file=$gtk_config_dir/gtk.css
    install -d "$gtk_config_dir"
    touch "$gtk_css_file"
    sed -i \
        '/\/\* coccoc-touch-ui:start \*\//,/\/\* coccoc-touch-ui:end \*\//d' \
        "$gtk_css_file"
    printf '\n' >> "$gtk_css_file"
    cat /etc/xdg/gtk-3.0/gtk.css >> "$gtk_css_file"
    chown abc:abc "$gtk_css_file"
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
