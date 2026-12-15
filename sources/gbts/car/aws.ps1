# Aws car: shows the AWS profile and region.
function GbtCarAws {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' '166'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'white'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $awsProfile = GbtSetting 'AWS_PROFILE' 'default'
    $region = GbtSetting 'AWS_DEFAULT_REGION' ''

    $display = GbtSettingBool 'GBT_CAR_AWS_DISPLAY' $true

    if ($display -and $region -eq '') {
        $section = $awsProfile

        if ($awsProfile -ne 'default') {
            $section = "profile $awsProfile"
        }

        $region = GbtIniValue (Join-Path (Join-Path (GbtHomeDir) '.aws') 'config') $section 'region'
    }

    return GbtNewCar (GbtModelAws) $display (GbtSettingBool 'GBT_CAR_AWS_WRAP' $false)
}
