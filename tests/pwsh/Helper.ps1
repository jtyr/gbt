# Common helpers for the Pester tests of the PowerShell implementation.

$script:GbtRoot = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path

# Starts every test with a clean environment so the settings of the user
# running the tests don't influence the results.
function Reset-GbtEnv {
    foreach ($var in Get-ChildItem Env:) {
        if ($var.Name -match '^(GBT_|AWS_|AZURE_|CLOUDSDK_|KUBECONFIG$|VIRTUAL_ENV$|XDG_CONFIG_HOME$)') {
            Remove-Item "Env:$($var.Name)"
        }
    }

    $Env:GBT__HOME = $script:GbtRoot
    $Env:GBT_SHELL = 'plain'
    $Env:GBT_CONFIG = ''

    $homeDir = Join-Path $TestDrive 'home'
    New-Item -ItemType Directory -Force $homeDir | Out-Null
    $Env:HOME = $homeDir
    $Env:USERPROFILE = $homeDir

    $work = Join-Path $TestDrive 'work'
    New-Item -ItemType Directory -Force $work | Out-Null
    Set-Location $work
}

# Creates a file and its directory.
function Write-GbtFile([string]$Path, [string[]]$Lines) {
    New-Item -ItemType Directory -Force (Split-Path $Path) | Out-Null
    [IO.File]::WriteAllText($Path, ($Lines -join "`n") + "`n")
}

# Runs the command and returns its exact stdout.
function Invoke-GbtProcess([string]$Command, [string[]]$Arguments) {
    $psi = New-Object Diagnostics.ProcessStartInfo $Command
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $psi.WorkingDirectory = (Get-Location).ProviderPath

    foreach ($a in $Arguments) {
        [void]$psi.ArgumentList.Add($a)
    }

    # The Go implementation reads the current directory from PWD
    $psi.Environment['PWD'] = (Get-Location).ProviderPath

    $p = [Diagnostics.Process]::Start($psi)
    $out = $p.StandardOutput.ReadToEnd()
    $p.WaitForExit()

    return $out
}

# Shows the escape sequences on separate lines to get readable differences.
function ConvertTo-GbtReadable([string]$Text) {
    return $Text.Replace([string][char]27, "`n\e").Replace([string][char]1, '\001').Replace([string][char]2, '\002')
}
