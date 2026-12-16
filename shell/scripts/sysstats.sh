#!/bin/sh
# System telemetry helpers for SysStats.qml.
#
# Subcommands:
#   sysstats.sh basic
#     Outputs the aggregate /proc/stat CPU line followed by MemTotal and
#     MemAvailable from /proc/meminfo.
#
#   sysstats.sh extra [mount ...]
#     Outputs the CPU package temperature (millidegrees C), a "---" separator,
#     and filesystem usage in bytes for the given mount paths plus other
#     mounted local disks (excluding other mounts on the disk that backs /).
#     With no paths it outputs no disk rows, so an empty diskMounts hides them.
#
# `extra` uses lsblk and jq when available to find the additional disks.

case ${1:-basic} in
basic)
    head -n 1 /proc/stat
    grep -E '^(MemTotal|MemAvailable):' /proc/meminfo
    ;;
extra)
    for hwmon_dir in /sys/class/hwmon/hwmon*; do
        case $(cat "$hwmon_dir/name" 2>/dev/null) in
        coretemp | k10temp | zenpower | cpu_thermal)
            cat "$hwmon_dir/temp1_input" 2>/dev/null
            break
            ;;
        esac
    done
    echo ---
    shift
    if [ "$#" -gt 0 ]; then
        LC_ALL=C df -B1 --output=target,size,used -- "$@" 2>/dev/null | tail -n +2
        if command -v lsblk >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
            lsblk -J -o NAME,TYPE,MOUNTPOINTS 2>/dev/null |
                jq -r '
def collect($disk):
  (if .type == "disk" then .name else $disk end) as $currentDisk
  | {
      device: (.name // ""),
      disk: $currentDisk,
      mounts: (((.mountpoints // []) + (if .mountpoint then [.mountpoint] else [] end))
               | map(select(type == "string" and startswith("/")))
               | unique)
    },
    ((.children // [])[] | collect($currentDisk));
[ .blockdevices[] | collect(null) ]
| (map(select(.mounts | index("/"))) | map(.disk) | unique) as $rootDisks
| map(select((.mounts | length) > 0 and .disk != null and (.disk as $d | ($rootDisks | index($d)) == null)))
| unique_by(.device)
| map(.mounts[0])
| unique
| .[]
' 2>/dev/null |
                while IFS= read -r mount_path; do
                    [ -n "$mount_path" ] || continue
                    already_listed=
                    for configured_path in "$@"; do
                        if [ "$configured_path" = "$mount_path" ]; then
                            already_listed=1
                            break
                        fi
                    done
                    [ -z "$already_listed" ] || continue
                    LC_ALL=C df -B1 --output=target,size,used -- "$mount_path" 2>/dev/null | tail -n +2
                done
        fi
    fi
    ;;
esac
