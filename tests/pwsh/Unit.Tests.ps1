# Unit tests of the functions which exist only in the PowerShell implementation.

BeforeAll {
    . (Join-Path $PSScriptRoot 'Helper.ps1')

    $Env:GBT_CONFIG = ''
    . (Join-Path $script:GbtRoot 'sources/gbts/gbts.ps1')
}

Describe 'Unit' {
    BeforeEach {
        Reset-GbtEnv
    }

    It 'returns the exit code' {
        GbtExitCode $true 5 | Should -Be 0
        GbtExitCode $false 5 | Should -Be 5
        GbtExitCode $false 0 | Should -Be 1
        GbtExitCode $false $null | Should -Be 1
    }

    It 'returns the base name like the Go path.Base' {
        GbtBaseName '' | Should -Be '.'
        GbtBaseName '/' | Should -Be '/'
        GbtBaseName '/a/b/' | Should -Be 'b'
        GbtBaseName 'a' | Should -Be 'a'
    }

    It 'reads the values from INI files' {
        $f = Join-Path $TestDrive 'x.ini'
        Write-GbtFile $f '[a]', 'k = 1', '[b]', '  k=2  ', 'other = x = y', '[c d]', 'k = 3'

        GbtIniValue $f 'a' 'k' | Should -Be '1'
        GbtIniValue $f 'b' 'k' | Should -Be '2'
        GbtIniValue $f 'b' 'other' | Should -Be 'x = y'
        GbtIniValue $f 'c d' 'k' | Should -Be '3'
        GbtIniValue $f 'x' 'k' | Should -Be ''
        GbtIniValue (Join-Path $TestDrive 'missing') 'a' 'k' | Should -Be ''
    }

    It 'reads the boolean settings' {
        foreach ($v in 'true', 'YES', '1') {
            $Env:GBT_X = $v
            GbtSettingBool 'GBT_X' $false | Should -BeTrue
        }

        foreach ($v in 'false', '0', 'x') {
            $Env:GBT_X = $v
            GbtSettingBool 'GBT_X' $true | Should -BeFalse
        }

        Remove-Item Env:GBT_X
        GbtSettingBool 'GBT_X' $true | Should -BeTrue
    }

    It 'loads the config without overriding the env vars' -Skip:$IsWindows {
        $bin = Join-Path $TestDrive 'bin'
        New-Item -ItemType Directory -Force $bin | Out-Null
        [IO.File]::WriteAllText((Join-Path $bin 'gbt'),
            "#!/bin/sh`ncat <<'END'`nif (`$null -eq `$env:GBT_A) { `$env:GBT_A = 'a' }`nif (`$null -eq `$env:GBT_B) { `$env:GBT_B = 'b' }`nEND`n")
        & chmod +x (Join-Path $bin 'gbt')

        $path = $Env:PATH
        $Env:PATH = "$bin$([IO.Path]::PathSeparator)$path"
        $Env:GBT_B = 'env'

        try {
            GbtLoadConfig
        } finally {
            $Env:PATH = $path
        }

        $Env:GBT_A | Should -Be 'a'
        $Env:GBT_B | Should -Be 'env'
    }

    It 'sets the start time of the last command' {
        Mock Get-History { [pscustomobject]@{ Id = 42; StartExecutionTime = [DateTime]::new(2001, 9, 9, 1, 46, 40, [DateTimeKind]::Utc) } }

        GbtExitCode $true 0 | Out-Null

        $Env:GBT_CAR_EXECTIME_SECS | Should -Be '1000000000'
    }
}
