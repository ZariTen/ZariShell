#!/usr/bin/env sh
# Discover Wayland session .desktop files in $1 and print tab-separated
# `<file>\t<key>=<value>` lines for Name, Exec, Icon, NoDisplay, and Hidden.
set -eu

sessions_dir="${1:-}"
[ -n "$sessions_dir" ] && [ -d "$sessions_dir" ] || exit 0

for desktop_file in "$sessions_dir"/*.desktop; do
    [ -f "$desktop_file" ] || continue
    in_entry=0
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            "[Desktop Entry]")
                in_entry=1
                ;;
            "["*"]")
                [ "$in_entry" -eq 1 ] && break
                in_entry=0
                ;;
            Name=*|Exec=*|Icon=*|NoDisplay=*|Hidden=*)
                [ "$in_entry" -eq 1 ] && printf "%s\t%s\n" "$desktop_file" "$line"
                ;;
        esac
    done < "$desktop_file"
done
