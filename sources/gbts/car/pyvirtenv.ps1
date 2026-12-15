# PyVirtEnv car: shows the name of the Python virtual environment.
function GbtCarPyvirtenv {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' '222'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'black'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $isVirtualEnv = (GbtSetting 'VIRTUAL_ENV' '') -ne ''

    return GbtNewCar (GbtModelPyvirtenv) `
    (GbtSettingBool 'GBT_CAR_PYVIRTENV_DISPLAY' $isVirtualEnv) `
    (GbtSettingBool 'GBT_CAR_PYVIRTENV_WRAP' $false)
}
