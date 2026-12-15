# Custom car: shows the output of a command or a text.
function GbtCarCustom([string]$Name) {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' '130'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'white'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $prefix = 'GBT_CAR_CUSTOM' + $Name.ToUpper()
    $defaultTextText = '?'
    $defaultTextCmd = GbtSetting "${prefix}_TEXT_CMD" ''
    $defaultDisplayCmd = GbtSetting "${prefix}_DISPLAY_CMD" ''
    $defaultDisplay = $true

    if ($defaultTextCmd -ne '') {
        $executor = GbtSetting "${prefix}_TEXT_EXECUTOR" (GbtSetting 'GBT_CAR_CUSTOM_EXECUTOR' 'sh')
        $param = GbtSetting "${prefix}_TEXT_EXECUTOR_PARAM" (GbtSetting 'GBT_CAR_CUSTOM_EXECUTOR_PARAM' '-c')
        $defaultTextText = (GbtRun $executor @($param, $defaultTextCmd)).Out
    }

    if ($defaultDisplayCmd -ne '') {
        $executor = GbtSetting "${prefix}_DISPLAY_EXECUTOR" (GbtSetting 'GBT_CAR_CUSTOM_EXECUTOR' 'sh')
        $param = GbtSetting "${prefix}_DISPLAY_EXECUTOR_PARAM" (GbtSetting 'GBT_CAR_CUSTOM_EXECUTOR_PARAM' '-c')

        if (-not (GbtIsTrue (GbtRun $executor @($param, $defaultDisplayCmd)).Out)) {
            $defaultDisplay = $false
        }
    }

    return GbtNewCar (GbtModelCustom) `
    (GbtSettingBool "${prefix}_DISPLAY" $defaultDisplay) `
    (GbtSettingBool "${prefix}_WRAP" $false)
}
