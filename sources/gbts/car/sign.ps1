# Sign car: shows the user or admin sign.
function GbtCarSign {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' 'default'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'default'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $symbolFormat = '{{ User }}'

    if (GbtIsAdmin) {
        $symbolFormat = '{{ Admin }}'
    }

    return GbtNewCar (GbtModelSign) `
    (GbtSettingBool 'GBT_CAR_SIGN_DISPLAY' $true) `
    (GbtSettingBool 'GBT_CAR_SIGN_WRAP' $false)
}
