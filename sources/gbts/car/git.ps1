# Git car: shows the Git branch and repository status.

# Kinds of the status, their symbols and the status codes (2nd column of the
# 'git status --porcelain' output).
$script:GbtGitStatusKinds = @(
    @{ Name = 'Added'; Symbol = [char]0x27F4; Code = 'A' }
    @{ Name = 'Copied'; Symbol = [char]0x2948; Code = 'C' }
    @{ Name = 'Deleted'; Symbol = [char]0x2796; Code = 'D' }
    @{ Name = 'Ignored'; Symbol = [char]0x25CB; Code = '!' }
    @{ Name = 'Modified'; Symbol = [char]0x271A; Code = 'M' }
    @{ Name = 'Renamed'; Symbol = [char]0x2972; Code = 'R' }
    @{ Name = 'Staged'; Symbol = [char]0x25CF; Code = ' ' }
    @{ Name = 'Unmerged'; Symbol = [char]0x2716; Code = 'U' }
    @{ Name = 'Untracked'; Symbol = [char]0x2026; Code = '?' }
)

# Returns the number of commits the repo is ahead/behind of the upstream.
function GbtCarGitCompareRemote([string]$Direction) {
    $r = GbtRun 'git' @('rev-list', '--count', $Direction)

    if ($r.Rc -eq 0 -and $r.Out -ne '0' -and $r.Out -ne '') {
        return $r.Out.Split(' ')[0]
    }

    return '0'
}

function GbtCarGit {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' 'light_gray'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'black'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $defaultRootFormat = GbtSetting 'GBT_CAR_GIT_FORMAT' ' {{ Icon }} {{ Head }} {{ Status }}{{ Ahead }}{{ Behind }} '

    $isGitDir = (GbtRun 'git' @('rev-parse', '--git-dir')).Rc -eq 0
    $display = GbtSettingBool 'GBT_CAR_GIT_DISPLAY' $isGitDir

    $defaultHeadText = ''
    $defaultStatusFormat = '{{ StatusClean }}'

    foreach ($k in $script:GbtGitStatusKinds) {
        Set-Variable "defaultStatus$($k.Name)Format" ''
        Set-Variable "defaultStatus$($k.Name)SymbolText" ''
        Set-Variable "defaultStatus$($k.Name)CountText" ''
    }

    foreach ($k in 'Ahead', 'Behind', 'Stash') {
        Set-Variable "default${k}Format" ''
        Set-Variable "default${k}SymbolText" ''
        Set-Variable "default${k}CountText" ''
    }

    if ($display) {
        if ($defaultRootFormat -match '{{\s*Head\s*}}') {
            $r = GbtRun 'git' @('symbolic-ref', 'HEAD')

            if ($r.Rc -gt 0) {
                $r = GbtRun 'git' @('describe', '--tags', '--exact-match', 'HEAD')

                if ($r.Rc -gt 0) {
                    $r = GbtRun 'git' @('rev-parse', '--short', 'HEAD')
                }
            }

            $defaultHeadText = ([regex]'refs/heads/').Replace($r.Out, '', 1)
        }

        if ($defaultRootFormat -match '{{\s*Status.*\s*}}') {
            # Don't trim the output as the first column can be a space
            $lines = @(& git status --porcelain 2>$null)

            if ($LASTEXITCODE -eq 0 -and $lines.Count -gt 0) {
                $defaultStatusFormat = '{{ StatusDirty }}'

                foreach ($k in $script:GbtGitStatusKinds) {
                    $count = @($lines | Where-Object { $_.Length -ge 4 -and $_[1] -eq $k.Code }).Count

                    if ($count -gt 0) {
                        $upper = $k.Name.ToUpper()

                        Set-Variable "defaultStatus$($k.Name)Format" (GbtSetting "GBT_CAR_GIT_STATUS_${upper}_FORMAT" "{{ Status$($k.Name)Symbol }}")
                        Set-Variable "defaultStatus$($k.Name)SymbolText" (GbtSetting "GBT_CAR_GIT_STATUS_${upper}_SYMBOL_TEXT" " $($k.Symbol)")
                        Set-Variable "defaultStatus$($k.Name)CountText" (GbtSetting "GBT_CAR_GIT_STATUS_${upper}_COUNT_TEXT" "$count")
                    }
                }
            }
        }

        $others = @(
            @{ Name = 'Ahead'; Symbol = [char]0x2B06; Count = { GbtCarGitCompareRemote '@{upstream}..HEAD' } }
            @{ Name = 'Behind'; Symbol = [char]0x2B07; Count = { GbtCarGitCompareRemote 'HEAD..@{upstream}' } }
            @{ Name = 'Stash'; Symbol = [char]0x2691; Count = {
                    $r = GbtRun 'git' @('stash', 'list')

                    if ($r.Rc -eq 0 -and $r.Out -ne '') {
                        return [string]$r.Out.Split("`n").Count
                    }

                    return '0'
                }
            }
        )

        foreach ($o in $others) {
            if ($defaultRootFormat -match "{{\s*$($o.Name).*\s*}}") {
                $count = & $o.Count

                if ($count -ne '0') {
                    $upper = $o.Name.ToUpper()

                    Set-Variable "default$($o.Name)Format" (GbtSetting "GBT_CAR_GIT_${upper}_FORMAT" "{{ $($o.Name)Symbol }}")
                    Set-Variable "default$($o.Name)SymbolText" (GbtSetting "GBT_CAR_GIT_${upper}_SYMBOL_TEXT" " $($o.Symbol)")
                    Set-Variable "default$($o.Name)CountText" (GbtSetting "GBT_CAR_GIT_${upper}_COUNT_TEXT" $count)
                }
            }
        }
    }

    return GbtNewCar (GbtModelGit) $display (GbtSettingBool 'GBT_CAR_GIT_WRAP' $false)
}
