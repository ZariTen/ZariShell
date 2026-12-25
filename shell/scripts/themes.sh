#!/bin/sh
# Filesystem helpers for Theme.qml.
#
# Subcommands:
#   themes.sh link <config_dir> <target_dir> <link_path>
#     Creates <config_dir> and updates the <link_path> symlink to <target_dir>.
#
#   themes.sh scan <link_path> <user_themes_dir> <packaged_themes_dir>
#     Prints the resolved active theme link followed by one tab-separated line
#     per discovered theme:
#       CURRENT <tab> <link_target> <tab> <real_target>
#       THEME   <tab> <theme_dir>   <tab> <real_dir>    <tab> <single_line_json>

set -u

subcommand=${1:-}
shift || true

emitted_real=" "

emit_theme() {
    theme_dir=$1
    real_parent=${2:-}
    [ -f "$theme_dir/theme.json" ] || return 0
    if [ -n "$real_parent" ] && [ ! -L "$theme_dir" ]; then
        real_dir="$real_parent/${theme_dir##*/}"
    else
        real_dir=$(readlink -f "$theme_dir" 2>/dev/null || printf '%s' "$theme_dir")
    fi
    case $emitted_real in *"|$real_dir|"*) return 0 ;; esac
    emitted_real="$emitted_real|$real_dir|"

    printf 'THEME\t%s\t%s\t' "$theme_dir" "$real_dir"
    while IFS= read -r _line || [ -n "$_line" ]; do
        case $_line in
        *"$tab_char"* | *"$cr_char"*)
            _clean=
            _rest=$_line
            while [ -n "$_rest" ]; do
                case $_rest in
                *"$tab_char"*)
                    _clean="${_clean}${_rest%%"$tab_char"*} "
                    _rest=${_rest#*"$tab_char"}
                    ;;
                *)
                    _clean="${_clean}${_rest}"
                    _rest=
                    ;;
                esac
            done
            _rest=$_clean
            _clean=
            while [ -n "$_rest" ]; do
                case $_rest in
                *"$cr_char"*)
                    _clean="${_clean}${_rest%%"$cr_char"*} "
                    _rest=${_rest#*"$cr_char"}
                    ;;
                *)
                    _clean="${_clean}${_rest}"
                    _rest=
                    ;;
                esac
            done
            printf '%s ' "$_clean"
            ;;
        *)
            printf '%s ' "$_line"
            ;;
        esac
    done < "$theme_dir/theme.json"
    printf '\n'
}

case $subcommand in
link)
    config_dir=$1
    target_dir=$2
    link_path=$3
    mkdir -p "$config_dir" && ln -sfn "$target_dir" "$link_path"
    ;;
scan)
    tab_char=$(printf '\t')
    cr_char=$(printf '\r')
    link_path=$1
    user_themes_dir=$2
    packaged_themes_dir=$3

    link_target=$(readlink "$link_path" 2>/dev/null || true)
    real_target=$(readlink -f "$link_path" 2>/dev/null || true)
    printf 'CURRENT\t%s\t%s\n' "$link_target" "$real_target"

    if [ -d "$user_themes_dir" ]; then
        real_user_dir=$(readlink -f "$user_themes_dir" 2>/dev/null || printf '%s' "$user_themes_dir")
        for candidate_dir in "$user_themes_dir"/*; do
            emit_theme "$candidate_dir" "$real_user_dir"
        done
    fi

    if [ -d "$packaged_themes_dir" ]; then
        real_packaged_dir=$(readlink -f "$packaged_themes_dir" 2>/dev/null || printf '%s' "$packaged_themes_dir")
        for candidate_dir in "$packaged_themes_dir"/*; do
            emit_theme "$candidate_dir" "$real_packaged_dir"
        done
    fi

    if [ -n "$real_target" ]; then
        emit_theme "$real_target" ""
    fi
    ;;
*)
    echo "Usage: themes.sh {link|scan} ..." >&2
    exit 1
    ;;
esac
