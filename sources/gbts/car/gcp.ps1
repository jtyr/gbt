# Gcp car: shows the GCP account, project and config.
function GbtCarGcp {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' '33'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'white'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $config = ''
    $account = GbtSetting 'CLOUDSDK_CORE_ACCOUNT' ''
    $project = GbtSetting 'CLOUDSDK_CORE_PROJECT' ''

    $display = GbtSettingBool 'GBT_CAR_GCP_DISPLAY' $true

    if ($display) {
        $credFile = GbtSetting 'CLOUDSDK_AUTH_CREDENTIAL_FILE_OVERRIDE' ''

        if ($credFile -ne '' -and (Test-Path -LiteralPath $credFile -PathType Leaf)) {
            try {
                $data = [IO.File]::ReadAllText($credFile) | ConvertFrom-Json

                if ($data.client_email -is [string]) {
                    $account = $data.client_email
                }
            } catch {
                Write-Debug "Failed to parse ${credFile}: $_"
            }
        }

        $sep = [IO.Path]::DirectorySeparatorChar

        if (GbtIsWindows) {
            $baseDir = GbtSetting 'APPDATA' (GbtSetting 'SystemDrive' 'C:')
        } else {
            $baseDir = "$(GbtHomeDir)$sep.config"
        }

        $configDir = GbtSetting 'CLOUDSDK_CONFIG' "$baseDir${sep}gcloud"
        $activeFile = "$configDir${sep}active_config"

        if (Test-Path -LiteralPath $activeFile -PathType Leaf) {
            $config = [IO.File]::ReadAllText($activeFile).Trim()
        }

        $configFile = "$configDir${sep}configurations${sep}config_$config"

        if ($account -eq '') {
            $account = GbtIniValue $configFile 'core' 'account'
        }

        if ($project -eq '') {
            $project = GbtIniValue $configFile 'core' 'project'
        }

        $aliases = GbtSetting 'GBT_CAR_GCP_PROJECT_ALIASES' ''

        if ($aliases -ne '') {
            foreach ($pair in $aliases.Split(',')) {
                $kv = $pair.Split('=')

                if ($kv.Count -eq 2 -and $project -eq $kv[0].Trim()) {
                    $project = $kv[1].Trim()
                    break
                }
            }
        }
    }

    return GbtNewCar (GbtModelGcp) $display (GbtSettingBool 'GBT_CAR_GCP_WRAP' $false)
}
