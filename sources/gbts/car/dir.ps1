# Dir car: shows the current directory.
function GbtCarDirPath {
    $maxDirNameLen = 255
    $sep = [string][IO.Path]::DirectorySeparatorChar
    # $Env:PWD isn't updated by Set-Location so use the current location
    $curDir = (Get-Location -PSProvider FileSystem).ProviderPath
    $dirSep = GbtSetting 'GBT_CAR_DIR_DIRSEP' $sep
    $userDirSign = GbtSetting 'GBT_CAR_DIR_HOMESIGN' '~'
    $depth = GbtSettingInt 'GBT_CAR_DIR_DEPTH' 1
    $nonCurLen = GbtSettingInt 'GBT_CAR_DIR_NONCURLEN' $maxDirNameLen
    $ret = ''

    if ($userDirSign -ne '') {
        $homeDir = GbtHomeDir
        $i = $curDir.IndexOf($homeDir, [StringComparison]::Ordinal)

        if ($homeDir -ne '' -and $i -ge 0) {
            $curDir = $curDir.Substring(0, $i) + $userDirSign + $curDir.Substring($i + $homeDir.Length)
        }
    }

    $dirs = $curDir.Split(@($sep), [StringSplitOptions]::None)
    $dirsLen = $dirs.Count

    if ($depth -gt $dirsLen) {
        $depth = $dirsLen
    }

    if ($depth -gt 1 -and $nonCurLen -lt $maxDirNameLen) {
        for ($i = 1; $i -lt $dirsLen - 1; $i++) {
            # Truncate by characters (StringInfo handles surrogate pairs)
            $si = New-Object Globalization.StringInfo $dirs[$i]

            if ($si.LengthInTextElements -gt $nonCurLen) {
                $dirs[$i] = $si.SubstringByTextElements(0, $nonCurLen)
            }
        }
    } elseif ($depth -eq 1 -and $dirsLen -eq 2 -and $dirs[1].Length -eq 0) {
        $ret += $dirs[0]
    }

    if ($curDir -eq $sep) {
        $ret += $dirSep
    } elseif ($curDir -eq $sep + $sep) {
        $ret += $dirSep + $dirSep
    } elseif ($curDir -eq '~') {
        $ret += $curDir
    } else {
        $ret += $dirs[($dirsLen - $depth)..($dirsLen - 1)] -join $dirSep
    }

    return $ret
}

function GbtCarDir {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' 'blue'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'light_gray'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $getDir = GbtCarDirPath

    return GbtNewCar (GbtModelDir) `
    (GbtSettingBool 'GBT_CAR_DIR_DISPLAY' $true) `
    (GbtSettingBool 'GBT_CAR_DIR_WRAP' $false)
}
