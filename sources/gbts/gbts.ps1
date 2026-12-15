# PowerShell implementation of GBT. Load it in the PowerShell profile:
#
#   $Env:GBT__HOME = '/path/to/gbt'
#   . "$Env:GBT__HOME/sources/gbts/gbts.ps1"
#
#   function prompt {
#       $rc = GbtExitCode $? $LASTEXITCODE
#       GbtMain $rc
#   }

$script:GbtCarDir = Join-Path $PSScriptRoot 'car'

. (Join-Path $script:GbtCarDir '_common.ps1')
. (Join-Path $script:GbtCarDir '_models.ps1')

foreach ($car in 'aws', 'azure', 'custom', 'dir', 'exectime', 'gcp', 'git', 'hostname', 'kubectl', 'os', 'pyvirtenv', 'sign', 'status', 'time') {
    . (Join-Path $script:GbtCarDir "$car.ps1")
}

# Returns the exit code of the last command from the values of $? and
# $LASTEXITCODE. It also sets the start time of the last command for the
# ExecTime car.
function GbtExitCode([bool]$Success, $LastExitCode) {
    $last = Get-History -Count 1

    if ($last -and $last.Id -ne $script:GbtLastHistoryId) {
        $script:GbtLastHistoryId = $last.Id
        $start = $last.StartExecutionTime.ToUniversalTime().Ticks - 621355968000000000
        $Env:GBT_CAR_EXECTIME_SECS = ($start / 1e7).ToString([Globalization.CultureInfo]::InvariantCulture)
    }

    if ($Success) {
        return 0
    }

    if ($LastExitCode) {
        return $LastExitCode
    }

    return 1
}

# Loads the settings from the config file if the GBT binary is available. The
# env vars take precedence over the config file.
function GbtLoadConfig {
    $gbt = Get-Command gbt -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1

    if ($gbt) {
        $code = & $gbt.Source -export pwsh 2>$null | Out-String

        if ($LASTEXITCODE -eq 0 -and $code) {
            Invoke-Expression $code
        }
    }
}

GbtLoadConfig
