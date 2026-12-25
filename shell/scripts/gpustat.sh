#!/bin/sh
# GPU stats for SysStats.qml. One tab-separated line per GPU:
#   vendor state busy% tempC vramUsedB vramTotalB freqMHz maxFreqMHz name
# (-1 = unknown). GPUs are found by scanning /sys/class/drm/card*/device and
# their own hwmon dir, so card/hwmon renumbering across boots doesn't matter.
# AMD/Intel read sysfs; NVIDIA uses nvidia-smi and is skipped (rows hidden)
# when that fails. Suspended (runtime PM) GPUs are not queried so they stay
# asleep. Pass --no-names to skip lspci when the caller already cached names.

skip_pci_lookup=0
if [ "${1:-}" = "--no-names" ]; then
    skip_pci_lookup=1
fi

has_lspci=0
if [ "$skip_pci_lookup" -eq 0 ] && command -v lspci >/dev/null 2>&1; then
    has_lspci=1
fi
has_nvidia_smi=0
if command -v nvidia-smi >/dev/null 2>&1; then
    has_nvidia_smi=1
fi

read_line() {
    line_val=
    [ -r "$1" ] && IFS= read -r line_val < "$1" 2>/dev/null || line_val=
}

read_uint_or_neg1() {
    uint_val=-1
    if [ -r "$1" ] && IFS= read -r _raw < "$1" 2>/dev/null; then
        case $_raw in
        '' | *[!0-9]*) ;;
        *) uint_val=$_raw ;;
        esac
    fi
}

lookup_pci_device_name() {
    pci_name=
    [ "$has_lspci" -eq 1 ] || return 0
    _lspci_out=$(lspci -vmm -s "$1" 2>/dev/null) || return 0
    while IFS= read -r _line; do
        case $_line in
        Device:*)
            pci_name=${_line#Device:}
            pci_name=${pci_name#"${pci_name%%[! 	]*}"}
            # "GA104 [GeForce RTX 3060]" -> "GeForce RTX 3060"
            case $pci_name in
            *\[*\]*)
                pci_name=${pci_name#*\[}
                pci_name=${pci_name%\]*}
                ;;
            esac
            break
            ;;
        esac
    done <<END
$_lspci_out
END
}

seen_devices=" "
for card_dir in /sys/class/drm/card*; do
    case ${card_dir##*/} in *-*) continue ;; esac
    [ -d "$card_dir/device" ] || continue
    device_dir=$(CDPATH='' cd -P -- "$card_dir/device" 2>/dev/null && pwd -P) || continue
    case $seen_devices in *" $device_dir "*) continue ;; esac
    seen_devices="$seen_devices$device_dir "
    read_line "$device_dir/class"
    case $line_val in 0x03*) ;; *) continue ;; esac

    pci_slot=${device_dir##*/}
    power_state=active
    read_line "$device_dir/power/runtime_status"
    if [ "$line_val" = suspended ]; then
        power_state=suspended
    fi

    busy_percent=-1
    temp_celsius=-1
    vram_used_bytes=-1
    vram_total_bytes=-1
    freq_mhz=-1
    max_freq_mhz=-1
    gpu_name=

    hwmon_dir=
    for candidate_hwmon in "$device_dir"/hwmon/hwmon*; do
        if [ -r "$candidate_hwmon/name" ]; then
            hwmon_dir=$candidate_hwmon
            break
        fi
    done

    read_line "$device_dir/vendor"
    case $line_val in
    0x1002) vendor=amd ;;
    0x8086) vendor=intel ;;
    0x10de) vendor=nvidia ;;
    *) vendor=other ;;
    esac

    if [ "$power_state" = active ]; then
        if [ -n "$hwmon_dir" ]; then
            read_uint_or_neg1 "$hwmon_dir/temp1_input"
            if [ "$uint_val" -ge 0 ]; then
                temp_celsius=$((uint_val / 1000))
            fi
        fi

        case $vendor in
        amd)
            read_uint_or_neg1 "$device_dir/gpu_busy_percent"; busy_percent=$uint_val
            read_uint_or_neg1 "$device_dir/mem_info_vram_used"; vram_used_bytes=$uint_val
            read_uint_or_neg1 "$device_dir/mem_info_vram_total"; vram_total_bytes=$uint_val
            read_line "$device_dir/product_name"; gpu_name=$line_val
            ;;
        intel)
            # No unprivileged busy counter; report the clock instead.
            if [ -r "$card_dir/gt_act_freq_mhz" ]; then
                read_uint_or_neg1 "$card_dir/gt_act_freq_mhz"; freq_mhz=$uint_val
                read_uint_or_neg1 "$card_dir/gt_RP0_freq_mhz"; max_freq_mhz=$uint_val
            elif [ -d "$device_dir/tile0/gt0/freq0" ]; then
                read_uint_or_neg1 "$device_dir/tile0/gt0/freq0/act_freq"; freq_mhz=$uint_val
                read_uint_or_neg1 "$device_dir/tile0/gt0/freq0/rp0_freq"; max_freq_mhz=$uint_val
            fi
            ;;
        nvidia)
            if [ "$has_nvidia_smi" -eq 1 ]; then
                _smi_out=$(nvidia-smi -i "$pci_slot" --format=csv,noheader,nounits \
                    --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,name 2>/dev/null)
                IFS= read -r _smi_line <<END
$_smi_out
END
                case $_smi_line in
                *,*,*,*,*)
                    _rest=$_smi_line
                    _u=${_rest%%,*}; _rest=${_rest#*,}
                    _t=${_rest%%,*}; _rest=${_rest#*,}
                    _mu=${_rest%%,*}; _rest=${_rest#*,}
                    _mt=${_rest%%,*}; _name=${_rest#*,}
                    _u=${_u#"${_u%%[! ]*}"}
                    _t=${_t#"${_t%%[! ]*}"}
                    _mu=${_mu#"${_mu%%[! ]*}"}
                    _mt=${_mt#"${_mt%%[! ]*}"}
                    _name=${_name#"${_name%%[! ]*}"}
                    case $_u in
                    '' | *[!0-9]*) ;;
                    *)
                        busy_percent=$_u
                        case $_t in
                        '' | . | *[!0-9.]* | *.*.*) temp_celsius=-1 ;;
                        *) temp_celsius=$_t ;;
                        esac
                        _mu=${_mu%%.*}
                        _mt=${_mt%%.*}
                        case $_mu in '' | *[!0-9]*) vram_used_bytes=-1 ;; *) vram_used_bytes=$((_mu * 1048576)) ;; esac
                        case $_mt in '' | *[!0-9]*) vram_total_bytes=-1 ;; *) vram_total_bytes=$((_mt * 1048576)) ;; esac
                        gpu_name=$_name
                        ;;
                    esac
                    ;;
                esac
            fi
            # No usable data (missing or crashing nvidia-smi): hide this GPU.
            [ "$busy_percent" -ge 0 ] || continue
            ;;
        esac
    fi

    if [ -z "$gpu_name" ]; then
        lookup_pci_device_name "$pci_slot"
        gpu_name=$pci_name
    fi
    [ -n "$gpu_name" ] || gpu_name="GPU $pci_slot"
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$vendor" "$power_state" "$busy_percent" "$temp_celsius" \
        "$vram_used_bytes" "$vram_total_bytes" "$freq_mhz" "$max_freq_mhz" "$gpu_name"
done
