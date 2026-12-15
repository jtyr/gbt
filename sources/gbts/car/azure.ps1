# Azure car: shows the Azure cloud, subscription and user.
function GbtCarAzure {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' '32'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'white'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $cloud = GbtSetting 'AZURE_CLOUD_NAME' ''
    $subscription = ''
    $userName = ''
    $userType = ''
    $state = ''
    $defaultsGroup = GbtSetting 'AZURE_DEFAULTS_GROUP' ''

    $display = GbtSettingBool 'GBT_CAR_AZURE_DISPLAY' $true

    if ($display) {
        $confDir = GbtSetting 'AZURE_CONFIG_DIR' ''

        if ($confDir -eq '') {
            $confDir = Join-Path (GbtHomeDir) '.azure'
        }

        if ($cloud -eq '') {
            $configFile = Join-Path $confDir 'config'
            $cloud = GbtIniValue $configFile 'cloud' 'name'

            if ($defaultsGroup -eq '') {
                $defaultsGroup = GbtIniValue $configFile 'defaults' 'group'
            }

            if ($cloud -eq '') {
                $cloud = 'AzureCloud'
            }
        }

        $subscrId = GbtIniValue (Join-Path $confDir 'clouds.config') $cloud 'subscription'
        $profileFile = Join-Path $confDir 'azureProfile.json'

        if ($subscrId -ne '' -and (Test-Path -LiteralPath $profileFile -PathType Leaf)) {
            try {
                # The file starts with BOM which is removed by ReadAllText
                $data = [IO.File]::ReadAllText($profileFile) | ConvertFrom-Json

                foreach ($s in $data.subscriptions) {
                    if ($s.id -eq $subscrId) {
                        $subscription = [string]$s.name
                        $userName = [string]$s.user.name
                        $userType = [string]$s.user.type
                        $state = [string]$s.state
                        break
                    }
                }
            } catch {
                Write-Debug "Failed to parse ${profileFile}: $_"
            }
        }
    }

    return GbtNewCar (GbtModelAzure) $display (GbtSettingBool 'GBT_CAR_AZURE_WRAP' $false)
}
