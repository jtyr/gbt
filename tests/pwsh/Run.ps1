# Runs the Pester tests or PSScriptAnalyzer (-Lint) of the PowerShell
# implementation. The modules are installed for the current user if missing.
param(
    # Run PSScriptAnalyzer instead of the tests
    [switch]$Lint,
    # Tests to run
    [string[]]$Path = @($PSScriptRoot)
)

$ErrorActionPreference = 'Stop'

function Import-GbtModule([string]$Name, [version]$MinimumVersion) {
    if (-not (Get-Module -ListAvailable $Name | Where-Object Version -GE $MinimumVersion)) {
        Install-Module $Name -MinimumVersion $MinimumVersion -Scope CurrentUser -Force -SkipPublisherCheck
    }

    Import-Module $Name -MinimumVersion $MinimumVersion
}

$root = Resolve-Path (Join-Path $PSScriptRoot '../..')

if ($Lint) {
    Import-GbtModule PSScriptAnalyzer 1.21.0

    $settings = Join-Path $root 'PSScriptAnalyzerSettings.psd1'
    $results = foreach ($dir in 'packaging', 'sources', 'tests/pwsh') {
        Invoke-ScriptAnalyzer -Path (Join-Path $root $dir) -Recurse -Settings $settings
    }

    $results | Format-Table ScriptName, Line, RuleName, Message -AutoSize -Wrap | Out-String -Width 200

    exit @($results).Count
}

Import-GbtModule Pester 5.5.0

$config = New-PesterConfiguration
$config.Run.Path = $Path
$config.Run.Exit = $true
$config.Output.Verbosity = 'Detailed'

Invoke-Pester -Configuration $config
