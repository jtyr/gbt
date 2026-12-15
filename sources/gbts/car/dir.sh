# shellcheck shell=bash
function GbtCarDir() {
    local text=''

    local homesign=${GBT_CAR_DIR_HOMESIGN-'~'}
    local dirsep=${GBT_CAR_DIR_DIRSEP-/}

    if [ -n "$homesign" ] && [[ $PWD == "$HOME" ]]; then
        text=$homesign
    elif [[ $PWD == '/' ]]; then
        text=$dirsep
    elif [[ $PWD == '//' ]]; then
        text=$dirsep$dirsep
    else
        local first=1
        local cur=1
        local pwd=$PWD
        local pwd_len=0

        local depth=${GBT_CAR_DIR_DEPTH:-1}

        if [[ -n $homesign ]]; then
            pwd=${pwd/$HOME/$homesign}
        fi

        # Split the path on slashes, ignoring empty parts
        local -a parts dirs=()
        IFS='/' read -ra parts <<< "$pwd"

        for d in "${parts[@]}"; do
            [ -n "$d" ] && dirs+=("$d")
        done

        pwd_len=${#dirs[@]}

        for d in "${dirs[@]}"; do
            if (( pwd_len - depth < cur )); then
                if (( pwd_len <= depth )); then
                    first=0
                fi

                if [[ $first != 1 ]] && [[ $d != "$homesign" ]]; then
                    text+=$dirsep
                fi

                if (( cur < pwd_len )); then
                    text+=${d::${GBT_CAR_DIR_NONCURLEN:-255}}
                else
                    text+=$d
                fi

                first=0
            fi

            cur=$(( cur + 1 ))
        done
    fi

    # The text is printed with 'echo -e' so keep the backslashes literal
    text=${text//\\/\\\\}

    local defaultRootBg=${GBT_CAR_BG:-blue}
    local defaultRootFg=${GBT_CAR_FG:-light_gray}
    local defaultRootFm=${GBT_CAR_FM:-none}

    local defaultSep="\x00"

    # shellcheck disable=SC2034,SC2154
    GBT_CAR=(
        [model-root-Bg]=${GBT_CAR_DIR_BG:-$defaultRootBg}
        [model-root-Fg]=${GBT_CAR_DIR_FG:-$defaultRootFg}
        [model-root-Fm]=${GBT_CAR_DIR_FM:-$defaultRootFm}
        [model-root-Text]=${GBT_CAR_DIR_FORMAT-' {{ Dir }} '}

        [model-Dir-Bg]=${GBT_CAR_DIR_DIR_BG:-${GBT_CAR_DIR_BG:-$defaultRootBg}}
        [model-Dir-Fg]=${GBT_CAR_DIR_DIR_FG:-${GBT_CAR_DIR_FG:-$defaultRootFg}}
        [model-Dir-Fm]=${GBT_CAR_DIR_DIR_FM:-${GBT_CAR_DIR_FM:-$defaultRootFm}}
        [model-Dir-Text]=${GBT_CAR_DIR_DIR_TEXT-$text}

        [model-Sep-Bg]=${GBT_CAR_DIR_SEP_BG:-${GBT_SEPARATOR_BG:-$defaultSep}}
        [model-Sep-Fg]=${GBT_CAR_DIR_SEP_FG:-${GBT_SEPARATOR_FG:-$defaultSep}}
        [model-Sep-Fm]=${GBT_CAR_DIR_SEP_FM:-${GBT_SEPARATOR_FM:-$defaultSep}}
        [model-Sep-Text]=${GBT_CAR_DIR_SEP_TEXT:-${GBT_CAR_DIR_SEP:-${GBT_SEPARATOR:-$defaultSep}}}

        [display]=${GBT_CAR_DIR_DISPLAY:-1}
        [wrap]=${GBT_CAR_DIR_WRAP:-0}
    )
}
