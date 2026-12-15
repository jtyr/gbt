# Os car: shows the symbol of the operating system.

# Returns the name of the OS like the Go implementation.
function GbtCarOsName {
    if ($null -ne $script:GbtOsNameCache) {
        return $script:GbtOsNameCache
    }

    if (GbtIsWindows) {
        $name = 'windows'
    } elseif ($IsMacOS) {
        $name = 'darwin'
    } else {
        $name = 'linux'

        if (Test-Path -LiteralPath '/etc/os-release' -PathType Leaf) {
            foreach ($line in [IO.File]::ReadAllLines('/etc/os-release')) {
                if ($line.Length -gt 3 -and $line.StartsWith('ID=')) {
                    $id = $line.Substring(3).Replace('"', '').Replace("'", '')

                    if ($script:GbtOsSymbols.ContainsKey($id)) {
                        $name = $id
                    }
                }
            }
        }
    }

    $script:GbtOsNameCache = $name

    return $name
}

function GbtCarOs {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' '235'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'white'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $name = (GbtSetting 'GBT_CAR_OS_NAME' (GbtCarOsName)).ToLower()
    $getOsSymbol = '?'
    $getOsColor = 'white'

    if ($script:GbtOsSymbols.ContainsKey($name)) {
        $getOsSymbol = $script:GbtOsSymbols[$name].Icon
        $getOsColor = $script:GbtOsSymbols[$name].Color
    }

    return GbtNewCar (GbtModelOs) `
    (GbtSettingBool 'GBT_CAR_OS_DISPLAY' $true) `
    (GbtSettingBool 'GBT_CAR_OS_WRAP' $false)
}
