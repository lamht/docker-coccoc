#!/usr/bin/with-contenv bash
set -euo pipefail

chmod 777 /downloads

defaults_dir=/defaults/xfce
profile_dir=/config/.config/xfce4/xfconf/xfce-perchannel-xml

apply_desktop_settings() {
    local panel_file=$1
    local wm_file=$2

    sed -i -E \
        -e '/<property name="icon-size" type="uint"/s/value="[0-9]+"/value="19"/' \
        -e '/<property name="size" type="uint"/s/value="[0-9]+"/value="44"/' \
        "$panel_file"
    sed -i -E \
        -e '/<property name="theme" type="string"/s/value="[^"]*"/value="Coccoc-Large"/' \
        -e '/<property name="button_layout" type="string"/s/value="[^"]*"/value="CHM|O"/' \
        "$wm_file"

    if ! grep -q '<property name="icon-size" type="uint" value="19"/>' "$panel_file" ||
        ! grep -q '<property name="size" type="uint" value="44"/>' "$panel_file" ||
        ! grep -q '<property name="theme" type="string" value="Coccoc-Large"/>' "$wm_file" ||
        ! grep -q '<property name="button_layout" type="string" value="CHM|O"/>' "$wm_file"; then
        echo "[desktop-config] Failed to apply the managed XFCE settings." >&2
        return 1
    fi
}

restore_string_property() {
    local target_file=$1
    local defaults_file=$2
    local property=$3
    local default_value
    local escaped_value

    default_value=$(sed -n -E \
        "/<property name=\"$property\" type=\"string\"/s/.*value=\"([^\"]*)\".*/\\1/p" \
        "$defaults_file" | head -n 1)
    if [[ -z "$default_value" ]] ||
        ! grep -Fq "<property name=\"$property\" type=\"string\"" "$target_file"; then
        echo "[desktop-config] Failed to restore XFCE property $property." >&2
        return 1
    fi

    escaped_value=$(printf '%s' "$default_value" | sed 's/[\\&|]/\\&/g')
    sed -i -E \
        "/<property name=\"$property\" type=\"string\"/s|value=\"[^\"]*\"|value=\"$escaped_value\"|" \
        "$target_file"
}

apply_desktop_settings \
    "$defaults_dir/xfce4-panel.xml" \
    "$defaults_dir/xfwm4.xml"

if [[ -d "$profile_dir" ]]; then
    for config_file in xfce4-panel.xml xfwm4.xml xfce4-desktop.xml xsettings.xml; do
        if [[ ! -e "$profile_dir/$config_file" ]]; then
            cp "$defaults_dir/$config_file" "$profile_dir/$config_file"
        fi
    done

    panel_file=$profile_dir/xfce4-panel.xml
    if grep -Fq '<property name="panel-2" type="empty">' "$panel_file" &&
        grep -Eq 'value="(applicationsmenu|appmenu-xfce|whiskermenu)"' "$panel_file"; then
        cp "$defaults_dir/xfce4-panel.xml" "$panel_file"
        echo "[desktop-config] Restored the base XFCE panel layout."
    fi

    apply_desktop_settings \
        "$panel_file" \
        "$profile_dir/xfwm4.xml"
    restore_string_property \
        "$profile_dir/xfce4-desktop.xml" \
        "$defaults_dir/xfce4-desktop.xml" \
        last-image
    restore_string_property \
        "$profile_dir/xsettings.xml" \
        "$defaults_dir/xsettings.xml" \
        ThemeName
    restore_string_property \
        "$profile_dir/xsettings.xml" \
        "$defaults_dir/xsettings.xml" \
        IconThemeName
    restore_string_property \
        "$profile_dir/xsettings.xml" \
        "$defaults_dir/xsettings.xml" \
        FontName
    chown abc:abc \
        "$panel_file" \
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
