# shellcheck shell=bash
# shellcheck disable=SC2154,SC2034
function GbtCarGit() {
    if [[ $GBT_CAR_GIT_DISPLAY == 0 ]]; then
        return
    fi

    local defaultRootBg=${GBT_CAR_BG:-light_gray}
    local defaultRootFg=${GBT_CAR_FG:-black}
    local defaultRootFm=${GBT_CAR_FM:-none}

    local defaultRootFormat=${GBT_CAR_GIT_FORMAT-' {{ Icon }} {{ Head }} {{ Status }}{{ Ahead }}{{ Behind }} '}
    local defaultHeadText=''
    local defaultStatusFormat='{{ StatusClean }}'
    local defaultStatusAddedCountText=''
    local defaultStatusAddedSymbolText=''
    local defaultStatusCopiedCountText=''
    local defaultStatusCopiedSymbolText=''
    local defaultStatusDeletedCountText=''
    local defaultStatusDeletedSymbolText=''
    local defaultStatusIgnoredCountText=''
    local defaultStatusIgnoredSymbolText=''
    local defaultStatusModifiedCountText=''
    local defaultStatusModifiedSymbolText=''
    local defaultStatusRenamedCountText=''
    local defaultStatusRenamedSymbolText=''
    local defaultStatusStagedCountText=''
    local defaultStatusStagedSymbolText=''
    local defaultStatusUnmergedCountText=''
    local defaultStatusUnmergedSymbolText=''
    local defaultStatusUntrackedCountText=''
    local defaultStatusUntrackedSymbolText=''
    local defaultAheadCountText=''
    local defaultAheadSymbolText=''
    local defaultBehindCountText=''
    local defaultBehindSymbolText=''
    local defaultStashCountText=''
    local defaultStashSymbolText=''
    local defaultSep="\x00"

    GbtDecorateUnicode "${GBT_CAR_GIT_ICON_TEXT-\xee\x82\xa0}"
    local defaultIconText=$GBT__RETVAL
    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_DIRTY_TEXT-\xe2\x9c\x98}"
    local defaultStatusDirtyText=$GBT__RETVAL
    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_CLEAN_TEXT-\xe2\x9c\x94}"
    local defaultStatusCleanText=$GBT__RETVAL

    local isGitDir=0

    if git rev-parse --git-dir 1>/dev/null 2>/dev/null; then
        isGitDir=1

        if [[ $defaultRootFormat =~ \{\{\ *Head\ *\}\} ]]; then
            defaultHeadText=$(git symbolic-ref HEAD 2>/dev/null)

            if [ -z "$defaultHeadText" ]; then
                defaultHeadText=$(git describe --tags --exact-match HEAD 2>/dev/null)

                if [ -z "$defaultHeadText" ]; then
                    defaultHeadText=$(git rev-parse --short HEAD 2>/dev/null)
                fi
            fi

            defaultHeadText=${defaultHeadText#refs/heads/}
        fi

        if [[ $defaultRootFormat =~ \{\{\ *Status.*\ *\}\} ]]; then
            declare -A status

            local IFS=$'\n'
            for line in $(git status --porcelain 2>/dev/null); do
                case "${line:1:1}" in
                    A)
                        ((status[added]++)) ;;
                    C)
                        ((status[copied]++)) ;;
                    D)
                        ((status[deleted]++)) ;;
                    !)
                        ((status[ignored]++)) ;;
                    M)
                        ((status[modified]++)) ;;
                    R)
                        ((status[renamed]++)) ;;
                    ' ')
                        ((status[staged]++)) ;;
                    U)
                        ((status[unmerged]++)) ;;
                    ?)
                        ((status[untracked]++)) ;;
                esac
            done

            if [[ ${#status[@]} -gt 0 ]]; then
                defaultStatusFormat='{{ StatusDirty }}'

                if [[ ${status[added]} -gt 0 ]]; then
                    defaultStatusAddedFormat=${GBT_CAR_GIT_STATUS_ADDED_FORMAT-'{{ StatusAddedSymbol }}'}
                    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_ADDED_SYMBOL_TEXT- \xe2\x9f\xb4}"
                    defaultStatusAddedSymbolText=$GBT__RETVAL
                    defaultStatusAddedCountText=${GBT_CAR_GIT_STATUS_ADDED_COUNT_TEXT-${status[added]}}
                fi

                if [[ ${status[copied]} -gt 0 ]]; then
                    defaultStatusCopiedFormat=${GBT_CAR_GIT_STATUS_COPIED_FORMAT-'{{ StatusCopiedSymbol }}'}
                    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_COPIED_SYMBOL_TEXT- \xe2\xa5\x88}"
                    defaultStatusCopiedSymbolText=$GBT__RETVAL
                    defaultStatusCopiedCountText=${GBT_CAR_GIT_STATUS_COPIED_COUNT_TEXT-${status[copied]}}
                fi

                if [[ ${status[deleted]} -gt 0 ]]; then
                    defaultStatusDeletedFormat=${GBT_CAR_GIT_STATUS_DELETED_FORMAT-'{{ StatusDeletedSymbol }}'}
                    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_DELETED_SYMBOL_TEXT- \xe2\x9e\x96}"
                    defaultStatusDeletedSymbolText=$GBT__RETVAL
                    defaultStatusDeletedCountText=${GBT_CAR_GIT_STATUS_DELETED_COUNT_TEXT-${status[deleted]}}
                fi

                if [[ ${status[ignored]} -gt 0 ]]; then
                    defaultStatusIgnoredFormat=${GBT_CAR_GIT_STATUS_IGNORED_FORMAT-'{{ StatusIgnoredSymbol }}'}
                    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_IGNORED_SYMBOL_TEXT- \xe2\x97\x8b}"
                    defaultStatusIgnoredSymbolText=$GBT__RETVAL
                    defaultStatusIgnoredCountText=${GBT_CAR_GIT_STATUS_IGNORED_COUNT_TEXT-${status[ignored]}}
                fi

                if [[ ${status[modified]} -gt 0 ]]; then
                    defaultStatusModifiedFormat=${GBT_CAR_GIT_STATUS_MODIFIED_FORMAT-'{{ StatusModifiedSymbol }}'}
                    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_MODIFIED_SYMBOL_TEXT- \xe2\x9c\x9a}"
                    defaultStatusModifiedSymbolText=$GBT__RETVAL
                    defaultStatusModifiedCountText=${GBT_CAR_GIT_STATUS_MODIFIED_COUNT_TEXT-${status[modified]}}
                fi

                if [[ ${status[renamed]} -gt 0 ]]; then
                    defaultStatusRenamedFormat=${GBT_CAR_GIT_STATUS_RENAMED_FORMAT-'{{ StatusRenamedSymbol }}'}
                    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_RENAMED_SYMBOL_TEXT- \xe2\xa5\xb2}"
                    defaultStatusRenamedSymbolText=$GBT__RETVAL
                    defaultStatusRenamedCountText=${GBT_CAR_GIT_STATUS_RENAMED_COUNT_TEXT-${status[renamed]}}
                fi

                if [[ ${status[staged]} -gt 0 ]]; then
                    defaultStatusStagedFormat=${GBT_CAR_GIT_STATUS_STAGED_FORMAT-'{{ StatusStagedSymbol }}'}
                    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_STAGED_SYMBOL_TEXT- \xe2\x97\x8f}"
                    defaultStatusStagedSymbolText=$GBT__RETVAL
                    defaultStatusStagedCountText=${GBT_CAR_GIT_STATUS_STAGED_COUNT_TEXT-${status[staged]}}
                fi

                if [[ ${status[unmerged]} -gt 0 ]]; then
                    defaultStatusUnmergedFormat=${GBT_CAR_GIT_STATUS_UNMERGED_FORMAT-'{{ StatusUnmergedSymbol }}'}
                    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_UNMERGED_SYMBOL_TEXT- \xe2\x9c\x96}"
                    defaultStatusUnmergedSymbolText=$GBT__RETVAL
                    defaultStatusUnmergedCountText=${GBT_CAR_GIT_STATUS_UNMERGED_COUNT_TEXT-${status[unmerged]}}
                fi

                if [[ ${status[untracked]} -gt 0 ]]; then
                    defaultStatusUntrackedFormat=${GBT_CAR_GIT_STATUS_UNTRACKED_FORMAT-'{{ StatusUntrackedSymbol }}'}
                    GbtDecorateUnicode "${GBT_CAR_GIT_STATUS_UNTRACKED_SYMBOL_TEXT- \xe2\x80\xa6}"
                    defaultStatusUntrackedSymbolText=$GBT__RETVAL
                    defaultStatusUntrackedCountText=${GBT_CAR_GIT_STATUS_UNTRACKED_COUNT_TEXT-${status[untracked]}}
                fi
            fi
        fi

        if [[ $defaultRootFormat =~ \{\{\ *Ahead.*\ *\}\} ]]; then
            local ahead
            ahead=$(git rev-list --count '@{upstream}..HEAD' 2>/dev/null || echo E)

            if [[ $ahead != 0 ]] && [[ $ahead != 'E' ]]; then
                defaultAheadFormat=${GBT_CAR_GIT_AHEAD_FORMAT-'{{ AheadSymbol }}'}
                GbtDecorateUnicode "${GBT_CAR_GIT_AHEAD_SYMBOL_TEXT- \xe2\xac\x86}"
                defaultAheadSymbolText=$GBT__RETVAL
                defaultAheadCountText=${GBT_CAR_GIT_AHEAD_COUNT_TEXT-$ahead}
            fi
        fi

        if [[ $defaultRootFormat =~ \{\{\ *Behind.*\ *\}\} ]]; then
            local behind
            behind=$(git rev-list --count 'HEAD..@{upstream}' 2>/dev/null || echo E)

            if [[ $behind != 0 ]] && [[ $behind != 'E' ]]; then
                defaultBehindFormat=${GBT_CAR_GIT_BEHIND_FORMAT-'{{ BehindSymbol }}'}
                GbtDecorateUnicode "${GBT_CAR_GIT_BEHIND_SYMBOL_TEXT- \xe2\xac\x87}"
                defaultBehindSymbolText=$GBT__RETVAL
                defaultBehindCountText=${GBT_CAR_GIT_BEHIND_COUNT_TEXT-$behind}
            fi
        fi

        if [[ $defaultRootFormat =~ \{\{\ *Stash.*\ *\}\} ]]; then
            local stash
            stash=$(git stash list 2>/dev/null | wc -l)

            if [[ $stash != 0 ]]; then
                defaultStashFormat=${GBT_CAR_GIT_STASH_FORMAT-'{{ StashSymbol }}'}
                GbtDecorateUnicode "${GBT_CAR_GIT_STASH_SYMBOL_TEXT- \xe2\x9a\x91}"
                defaultStashSymbolText=$GBT__RETVAL
                defaultStashCountText=${GBT_CAR_GIT_STASH_COUNT_TEXT-$stash}
            fi
        fi
    fi

    GBT_CAR=(
        [model-root-Bg]=${GBT_CAR_GIT_BG:-$defaultRootBg}
        [model-root-Fg]=${GBT_CAR_GIT_FG:-$defaultRootFg}
        [model-root-Fm]=${GBT_CAR_GIT_FM:-$defaultRootFm}
        [model-root-Text]=$defaultRootFormat

        [model-Icon-Bg]=${GBT_CAR_GIT_ICON_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-Icon-Fg]=${GBT_CAR_GIT_ICON_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-Icon-Fm]=${GBT_CAR_GIT_ICON_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-Icon-Text]=$defaultIconText

        [model-Head-Bg]=${GBT_CAR_GIT_HEAD_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-Head-Fg]=${GBT_CAR_GIT_HEAD_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-Head-Fm]=${GBT_CAR_GIT_HEAD_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-Head-Text]=${GBT_CAR_GIT_HEAD_TEXT-$defaultHeadText}

        [model-Status-Bg]=${GBT_CAR_GIT_STATUS_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-Status-Fg]=${GBT_CAR_GIT_STATUS_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-Status-Fm]=${GBT_CAR_GIT_STATUS_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-Status-Text]=${GBT_CAR_GIT_STATUS_FORMAT-$defaultStatusFormat}

        [model-StatusDirty-Bg]=${GBT_CAR_GIT_STATUS_DIRTY_BG:-${GBT_CAR_GIT_STATUS_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusDirty-Fg]=${GBT_CAR_GIT_STATUS_DIRTY_FG:-${GBT_CAR_GIT_STATUS_FG:-${GBT_CAR_GIT_FG:-${GBT_CAR_FG:-red}}}}
        [model-StatusDirty-Fm]=${GBT_CAR_GIT_STATUS_DIRTY_FM:-${GBT_CAR_GIT_STATUS_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusDirty-Text]=$defaultStatusDirtyText

        [model-StatusClean-Bg]=${GBT_CAR_GIT_STATUS_CLEAN_BG:-${GBT_CAR_GIT_STATUS_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusClean-Fg]=${GBT_CAR_GIT_STATUS_CLEAN_FG:-${GBT_CAR_GIT_STATUS_FG:-${GBT_CAR_GIT_FG:-${GBT_CAR_FG:-green}}}}
        [model-StatusClean-Fm]=${GBT_CAR_GIT_STATUS_CLEAN_FM:-${GBT_CAR_GIT_STATUS_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusClean-Text]=$defaultStatusCleanText

        [model-StatusAdded-Bg]=${GBT_CAR_GIT_STATUS_ADDED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-StatusAdded-Fg]=${GBT_CAR_GIT_STATUS_ADDED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-StatusAdded-Fm]=${GBT_CAR_GIT_STATUS_ADDED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-StatusAdded-Text]=$defaultStatusAddedFormat

        [model-StatusAddedSymbol-Bg]=${GBT_CAR_GIT_STATUS_ADDED_SYMBOL_BG:-${GBT_CAR_GIT_STATUS_ADDED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusAddedSymbol-Fg]=${GBT_CAR_GIT_STATUS_ADDED_SYMBOL_FG:-${GBT_CAR_GIT_STATUS_ADDED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusAddedSymbol-Fm]=${GBT_CAR_GIT_STATUS_ADDED_SYMBOL_FM:-${GBT_CAR_GIT_STATUS_ADDED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusAddedSymbol-Text]=$defaultStatusAddedSymbolText

        [model-StatusAddedCount-Bg]=${GBT_CAR_GIT_STATUS_ADDED_COUNT_BG:-${GBT_CAR_GIT_STATUS_ADDED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusAddedCount-Fg]=${GBT_CAR_GIT_STATUS_ADDED_COUNT_FG:-${GBT_CAR_GIT_STATUS_ADDED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusAddedCount-Fm]=${GBT_CAR_GIT_STATUS_ADDED_COUNT_FM:-${GBT_CAR_GIT_STATUS_ADDED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusAddedCount-Text]=$defaultStatusAddedCountText

        [model-StatusCopied-Bg]=${GBT_CAR_GIT_STATUS_COPIED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-StatusCopied-Fg]=${GBT_CAR_GIT_STATUS_COPIED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-StatusCopied-Fm]=${GBT_CAR_GIT_STATUS_COPIED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-StatusCopied-Text]=$defaultStatusCopiedFormat

        [model-StatusCopiedSymbol-Bg]=${GBT_CAR_GIT_STATUS_COPIED_SYMBOL_BG:-${GBT_CAR_GIT_STATUS_COPIED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusCopiedSymbol-Fg]=${GBT_CAR_GIT_STATUS_COPIED_SYMBOL_FG:-${GBT_CAR_GIT_STATUS_COPIED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusCopiedSymbol-Fm]=${GBT_CAR_GIT_STATUS_COPIED_SYMBOL_FM:-${GBT_CAR_GIT_STATUS_COPIED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusCopiedSymbol-Text]=$defaultStatusCopiedSymbolText

        [model-StatusCopiedCount-Bg]=${GBT_CAR_GIT_STATUS_COPIED_COUNT_BG:-${GBT_CAR_GIT_STATUS_COPIED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusCopiedCount-Fg]=${GBT_CAR_GIT_STATUS_COPIED_COUNT_FG:-${GBT_CAR_GIT_STATUS_COPIED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusCopiedCount-Fm]=${GBT_CAR_GIT_STATUS_COPIED_COUNT_FM:-${GBT_CAR_GIT_STATUS_COPIED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusCopiedCount-Text]=$defaultStatusCopiedCountText

        [model-StatusDeleted-Bg]=${GBT_CAR_GIT_STATUS_DELETED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-StatusDeleted-Fg]=${GBT_CAR_GIT_STATUS_DELETED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-StatusDeleted-Fm]=${GBT_CAR_GIT_STATUS_DELETED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-StatusDeleted-Text]=$defaultStatusDeletedFormat

        [model-StatusDeletedSymbol-Bg]=${GBT_CAR_GIT_STATUS_DELETED_SYMBOL_BG:-${GBT_CAR_GIT_STATUS_DELETED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusDeletedSymbol-Fg]=${GBT_CAR_GIT_STATUS_DELETED_SYMBOL_FG:-${GBT_CAR_GIT_STATUS_DELETED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusDeletedSymbol-Fm]=${GBT_CAR_GIT_STATUS_DELETED_SYMBOL_FM:-${GBT_CAR_GIT_STATUS_DELETED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusDeletedSymbol-Text]=$defaultStatusDeletedSymbolText

        [model-StatusDeletedCount-Bg]=${GBT_CAR_GIT_STATUS_DELETED_COUNT_BG:-${GBT_CAR_GIT_STATUS_DELETED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusDeletedCount-Fg]=${GBT_CAR_GIT_STATUS_DELETED_COUNT_FG:-${GBT_CAR_GIT_STATUS_DELETED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusDeletedCount-Fm]=${GBT_CAR_GIT_STATUS_DELETED_COUNT_FM:-${GBT_CAR_GIT_STATUS_DELETED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusDeletedCount-Text]=$defaultStatusDeletedCountText

        [model-StatusIgnored-Bg]=${GBT_CAR_GIT_STATUS_IGNORED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-StatusIgnored-Fg]=${GBT_CAR_GIT_STATUS_IGNORED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-StatusIgnored-Fm]=${GBT_CAR_GIT_STATUS_IGNORED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-StatusIgnored-Text]=$defaultStatusIgnoredFormat

        [model-StatusIgnoredSymbol-Bg]=${GBT_CAR_GIT_STATUS_IGNORED_SYMBOL_BG:-${GBT_CAR_GIT_STATUS_IGNORED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusIgnoredSymbol-Fg]=${GBT_CAR_GIT_STATUS_IGNORED_SYMBOL_FG:-${GBT_CAR_GIT_STATUS_IGNORED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusIgnoredSymbol-Fm]=${GBT_CAR_GIT_STATUS_IGNORED_SYMBOL_FM:-${GBT_CAR_GIT_STATUS_IGNORED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusIgnoredSymbol-Text]=$defaultStatusIgnoredSymbolText

        [model-StatusIgnoredCount-Bg]=${GBT_CAR_GIT_STATUS_IGNORED_COUNT_BG:-${GBT_CAR_GIT_STATUS_IGNORED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusIgnoredCount-Fg]=${GBT_CAR_GIT_STATUS_IGNORED_COUNT_FG:-${GBT_CAR_GIT_STATUS_IGNORED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusIgnoredCount-Fm]=${GBT_CAR_GIT_STATUS_IGNORED_COUNT_FM:-${GBT_CAR_GIT_STATUS_IGNORED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusIgnoredCount-Text]=$defaultStatusIgnoredCountText

        [model-StatusModified-Bg]=${GBT_CAR_GIT_STATUS_MODIFIED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-StatusModified-Fg]=${GBT_CAR_GIT_STATUS_MODIFIED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-StatusModified-Fm]=${GBT_CAR_GIT_STATUS_MODIFIED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-StatusModified-Text]=$defaultStatusModifiedFormat

        [model-StatusModifiedSymbol-Bg]=${GBT_CAR_GIT_STATUS_MODIFIED_SYMBOL_BG:-${GBT_CAR_GIT_STATUS_MODIFIED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusModifiedSymbol-Fg]=${GBT_CAR_GIT_STATUS_MODIFIED_SYMBOL_FG:-${GBT_CAR_GIT_STATUS_MODIFIED_FG:-${GBT_CAR_GIT_FG:-${GBT_CAR_FG:-blue}}}}
        [model-StatusModifiedSymbol-Fm]=${GBT_CAR_GIT_STATUS_MODIFIED_SYMBOL_FM:-${GBT_CAR_GIT_STATUS_MODIFIED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusModifiedSymbol-Text]=$defaultStatusModifiedSymbolText

        [model-StatusModifiedCount-Bg]=${GBT_CAR_GIT_STATUS_MODIFIED_COUNT_BG:-${GBT_CAR_GIT_STATUS_MODIFIED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusModifiedCount-Fg]=${GBT_CAR_GIT_STATUS_MODIFIED_COUNT_FG:-${GBT_CAR_GIT_STATUS_MODIFIED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusModifiedCount-Fm]=${GBT_CAR_GIT_STATUS_MODIFIED_COUNT_FM:-${GBT_CAR_GIT_STATUS_MODIFIED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusModifiedCount-Text]=$defaultStatusModifiedCountText

        [model-StatusRenamed-Bg]=${GBT_CAR_GIT_STATUS_RENAMED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-StatusRenamed-Fg]=${GBT_CAR_GIT_STATUS_RENAMED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-StatusRenamed-Fm]=${GBT_CAR_GIT_STATUS_RENAMED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-StatusRenamed-Text]=$defaultStatusRenamedFormat

        [model-StatusRenamedSymbol-Bg]=${GBT_CAR_GIT_STATUS_RENAMED_SYMBOL_BG:-${GBT_CAR_GIT_STATUS_RENAMED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusRenamedSymbol-Fg]=${GBT_CAR_GIT_STATUS_RENAMED_SYMBOL_FG:-${GBT_CAR_GIT_STATUS_RENAMED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusRenamedSymbol-Fm]=${GBT_CAR_GIT_STATUS_RENAMED_SYMBOL_FM:-${GBT_CAR_GIT_STATUS_RENAMED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusRenamedSymbol-Text]=$defaultStatusRenamedSymbolText

        [model-StatusRenamedCount-Bg]=${GBT_CAR_GIT_STATUS_RENAMED_COUNT_BG:-${GBT_CAR_GIT_STATUS_RENAMED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusRenamedCount-Fg]=${GBT_CAR_GIT_STATUS_RENAMED_COUNT_FG:-${GBT_CAR_GIT_STATUS_RENAMED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusRenamedCount-Fm]=${GBT_CAR_GIT_STATUS_RENAMED_COUNT_FM:-${GBT_CAR_GIT_STATUS_RENAMED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusRenamedCount-Text]=$defaultStatusRenamedCountText

        [model-StatusStaged-Bg]=${GBT_CAR_GIT_STATUS_STAGED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-StatusStaged-Fg]=${GBT_CAR_GIT_STATUS_STAGED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-StatusStaged-Fm]=${GBT_CAR_GIT_STATUS_STAGED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-StatusStaged-Text]=$defaultStatusStagedFormat

        [model-StatusStagedSymbol-Bg]=${GBT_CAR_GIT_STATUS_STAGED_SYMBOL_BG:-${GBT_CAR_GIT_STATUS_STAGED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusStagedSymbol-Fg]=${GBT_CAR_GIT_STATUS_STAGED_SYMBOL_FG:-${GBT_CAR_GIT_STATUS_STAGED_FG:-${GBT_CAR_GIT_FG:-${GBT_CAR_FG:-red}}}}
        [model-StatusStagedSymbol-Fm]=${GBT_CAR_GIT_STATUS_STAGED_SYMBOL_FM:-${GBT_CAR_GIT_STATUS_STAGED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusStagedSymbol-Text]=$defaultStatusStagedSymbolText

        [model-StatusStagedCount-Bg]=${GBT_CAR_GIT_STATUS_STAGED_COUNT_BG:-${GBT_CAR_GIT_STATUS_STAGED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusStagedCount-Fg]=${GBT_CAR_GIT_STATUS_STAGED_COUNT_FG:-${GBT_CAR_GIT_STATUS_STAGED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusStagedCount-Fm]=${GBT_CAR_GIT_STATUS_STAGED_COUNT_FM:-${GBT_CAR_GIT_STATUS_STAGED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusStagedCount-Text]=$defaultStatusStagedCountText

        [model-StatusUnmerged-Bg]=${GBT_CAR_GIT_STATUS_UNMERGED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-StatusUnmerged-Fg]=${GBT_CAR_GIT_STATUS_UNMERGED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-StatusUnmerged-Fm]=${GBT_CAR_GIT_STATUS_UNMERGED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-StatusUnmerged-Text]=$defaultStatusUnmergedFormat

        [model-StatusUnmergedSymbol-Bg]=${GBT_CAR_GIT_STATUS_UNMERGED_SYMBOL_BG:-${GBT_CAR_GIT_STATUS_UNMERGED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusUnmergedSymbol-Fg]=${GBT_CAR_GIT_STATUS_UNMERGED_SYMBOL_FG:-${GBT_CAR_GIT_STATUS_UNMERGED_FG:-${GBT_CAR_GIT_FG:-${GBT_CAR_FG:-red}}}}
        [model-StatusUnmergedSymbol-Fm]=${GBT_CAR_GIT_STATUS_UNMERGED_SYMBOL_FM:-${GBT_CAR_GIT_STATUS_UNMERGED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusUnmergedSymbol-Text]=$defaultStatusUnmergedSymbolText

        [model-StatusUnmergedCount-Bg]=${GBT_CAR_GIT_STATUS_UNMERGED_COUNT_BG:-${GBT_CAR_GIT_STATUS_UNMERGED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusUnmergedCount-Fg]=${GBT_CAR_GIT_STATUS_UNMERGED_COUNT_FG:-${GBT_CAR_GIT_STATUS_UNMERGED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusUnmergedCount-Fm]=${GBT_CAR_GIT_STATUS_UNMERGED_COUNT_FM:-${GBT_CAR_GIT_STATUS_UNMERGED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusUnmergedCount-Text]=$defaultStatusUnmergedCountText

        [model-StatusUntracked-Bg]=${GBT_CAR_GIT_STATUS_UNTRACKED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-StatusUntracked-Fg]=${GBT_CAR_GIT_STATUS_UNTRACKED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-StatusUntracked-Fm]=${GBT_CAR_GIT_STATUS_UNTRACKED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-StatusUntracked-Text]=$defaultStatusUntrackedFormat

        [model-StatusUntrackedSymbol-Bg]=${GBT_CAR_GIT_STATUS_UNTRACKED_SYMBOL_BG:-${GBT_CAR_GIT_STATUS_UNTRACKED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusUntrackedSymbol-Fg]=${GBT_CAR_GIT_STATUS_UNTRACKED_SYMBOL_FG:-${GBT_CAR_GIT_STATUS_UNTRACKED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusUntrackedSymbol-Fm]=${GBT_CAR_GIT_STATUS_UNTRACKED_SYMBOL_FM:-${GBT_CAR_GIT_STATUS_UNTRACKED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusUntrackedSymbol-Text]=$defaultStatusUntrackedSymbolText

        [model-StatusUntrackedCount-Bg]=${GBT_CAR_GIT_STATUS_UNTRACKED_COUNT_BG:-${GBT_CAR_GIT_STATUS_UNTRACKED_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StatusUntrackedCount-Fg]=${GBT_CAR_GIT_STATUS_UNTRACKED_COUNT_FG:-${GBT_CAR_GIT_STATUS_UNTRACKED_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StatusUntrackedCount-Fm]=${GBT_CAR_GIT_STATUS_UNTRACKED_COUNT_FM:-${GBT_CAR_GIT_STATUS_UNTRACKED_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StatusUntrackedCount-Text]=$defaultStatusUntrackedCountText

        [model-Ahead-Bg]=${GBT_CAR_GIT_AHEAD_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-Ahead-Fg]=${GBT_CAR_GIT_AHEAD_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-Ahead-Fm]=${GBT_CAR_GIT_AHEAD_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-Ahead-Text]=$defaultAheadFormat

        [model-AheadSymbol-Bg]=${GBT_CAR_GIT_AHEAD_SYMBOL_BG:-${GBT_CAR_GIT_AHEAD_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-AheadSymbol-Fg]=${GBT_CAR_GIT_AHEAD_SYMBOL_FG:-${GBT_CAR_GIT_AHEAD_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-AheadSymbol-Fm]=${GBT_CAR_GIT_AHEAD_SYMBOL_FM:-${GBT_CAR_GIT_AHEAD_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-AheadSymbol-Text]=$defaultAheadSymbolText

        [model-AheadCount-Bg]=${GBT_CAR_GIT_AHEAD_COUNT_BG:-${GBT_CAR_GIT_AHEAD_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-AheadCount-Fg]=${GBT_CAR_GIT_AHEAD_COUNT_FG:-${GBT_CAR_GIT_AHEAD_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-AheadCount-Fm]=${GBT_CAR_GIT_AHEAD_COUNT_FM:-${GBT_CAR_GIT_AHEAD_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-AheadCount-Text]=$defaultAheadCountText

        [model-Behind-Bg]=${GBT_CAR_GIT_BEHIND_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-Behind-Fg]=${GBT_CAR_GIT_BEHIND_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-Behind-Fm]=${GBT_CAR_GIT_BEHIND_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-Behind-Text]=$defaultBehindFormat

        [model-BehindSymbol-Bg]=${GBT_CAR_GIT_BEHIND_SYMBOL_BG:-${GBT_CAR_GIT_BEHIND_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-BehindSymbol-Fg]=${GBT_CAR_GIT_BEHIND_SYMBOL_FG:-${GBT_CAR_GIT_BEHIND_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-BehindSymbol-Fm]=${GBT_CAR_GIT_BEHIND_SYMBOL_FM:-${GBT_CAR_GIT_BEHIND_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-BehindSymbol-Text]=$defaultBehindSymbolText

        [model-BehindCount-Bg]=${GBT_CAR_GIT_BEHIND_COUNT_BG:-${GBT_CAR_GIT_BEHIND_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-BehindCount-Fg]=${GBT_CAR_GIT_BEHIND_COUNT_FG:-${GBT_CAR_GIT_BEHIND_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-BehindCount-Fm]=${GBT_CAR_GIT_BEHIND_COUNT_FM:-${GBT_CAR_GIT_BEHIND_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-BehindCount-Text]=$defaultBehindCountText

        [model-Stash-Bg]=${GBT_CAR_GIT_STASH_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}
        [model-Stash-Fg]=${GBT_CAR_GIT_STASH_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}
        [model-Stash-Fm]=${GBT_CAR_GIT_STASH_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}
        [model-Stash-Text]=$defaultStashFormat

        [model-StashSymbol-Bg]=${GBT_CAR_GIT_STASH_SYMBOL_BG:-${GBT_CAR_GIT_STASH_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StashSymbol-Fg]=${GBT_CAR_GIT_STASH_SYMBOL_FG:-${GBT_CAR_GIT_STASH_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StashSymbol-Fm]=${GBT_CAR_GIT_STASH_SYMBOL_FM:-${GBT_CAR_GIT_STASH_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StashSymbol-Text]=$defaultStashSymbolText

        [model-StashCount-Bg]=${GBT_CAR_GIT_STASH_COUNT_BG:-${GBT_CAR_GIT_STASH_BG:-${GBT_CAR_GIT_BG:-$defaultRootBg}}}
        [model-StashCount-Fg]=${GBT_CAR_GIT_STASH_COUNT_FG:-${GBT_CAR_GIT_STASH_FG:-${GBT_CAR_GIT_FG:-$defaultRootFg}}}
        [model-StashCount-Fm]=${GBT_CAR_GIT_STASH_COUNT_FM:-${GBT_CAR_GIT_STASH_FM:-${GBT_CAR_GIT_FM:-$defaultRootFm}}}
        [model-StashCount-Text]=$defaultStashCountText

        [model-Sep-Bg]=${GBT_CAR_GIT_SEP_BG:-${GBT_SEPARATOR_BG:-$defaultSep}}
        [model-Sep-Fg]=${GBT_CAR_GIT_SEP_FG:-${GBT_SEPARATOR_FG:-$defaultSep}}
        [model-Sep-Fm]=${GBT_CAR_GIT_SEP_FM:-${GBT_SEPARATOR_FM:-$defaultSep}}
        [model-Sep-Text]=${GBT_CAR_GIT_SEP_TEXT:-${GBT_CAR_GIT_SEP:-${GBT_SEPARATOR:-$defaultSep}}}

        [display]=${GBT_CAR_GIT_DISPLAY:-$isGitDir}
        [wrap]=${GBT_CAR_GIT_WRAP:-0}
    )
}
