# Compares the output of the Go and the PowerShell implementations.

BeforeAll {
    . (Join-Path $PSScriptRoot 'Helper.ps1')

    $script:GoGbt = Join-Path ([IO.Path]::GetTempPath()) "gbt-pester-$PID"

    if ($IsWindows) {
        $script:GoGbt += '.exe'
    }

    Push-Location $script:GbtRoot
    & go build -o $script:GoGbt ./cmd/gbt
    Pop-Location

    $Env:GBT_CONFIG = ''
    . (Join-Path $script:GbtRoot 'sources/gbts/gbts.ps1')

    # Compares the outputs for all the shells.
    function Assert-GbtSame {
        param([string[]]$GoArgs = @(), [hashtable]$PsArgs = @{})

        foreach ($shell in 'plain', 'bash', 'zsh', '_bash', 'pwsh') {
            $Env:GBT_SHELL = $shell

            $go = Invoke-GbtProcess $script:GoGbt $GoArgs
            $ps = GbtMain @PsArgs

            ConvertTo-GbtReadable $ps | Should -BeExactly (ConvertTo-GbtReadable $go) -Because "shell $shell"
        }
    }
}

AfterAll {
    Remove-Item -Force -ErrorAction SilentlyContinue $script:GoGbt
}

Describe 'Comparison with the Go implementation' {
    BeforeEach {
        Reset-GbtEnv
    }

    It 'default prompt' {
        $Env:GBT_CAR_OS_NAME = 'linux'

        Assert-GbtSame @('1') @{ Status = '1' }
    }

    It 'status car' {
        $Env:GBT_CARS = 'status'
        $Env:GBT_CAR_STATUS_FORMAT = ' {{ Code }} {{ Signal }} {{ Symbol }} '

        foreach ($code in '0', '1', '130', '255') {
            Assert-GbtSame @($code) @{ Status = $code }
        }

        Assert-GbtSame

        $Env:GBT_CAR_STATUS_DISPLAY = '1'
        Assert-GbtSame @('0') @{ Status = '0' }
    }

    It 'dir car' {
        $Env:GBT_CARS = 'dir'
        # Non-ASCII characters are written as codes to keep the file ASCII
        $utf = "$([char]0x17E)lu$([char]0x165)"
        $dir = New-Item -ItemType Directory -Force (Join-Path $TestDrive "work/my dir/a&b/$utf/x")
        Set-Location -LiteralPath $dir.FullName

        Assert-GbtSame

        $Env:GBT_CAR_DIR_DEPTH = '3'
        Assert-GbtSame

        $Env:GBT_CAR_DIR_DEPTH = '10'
        $Env:GBT_CAR_DIR_NONCURLEN = '1'
        Assert-GbtSame

        $Env:GBT_CAR_DIR_DIRSEP = ' > '
        Assert-GbtSame

        Set-Location $Env:HOME
        Assert-GbtSame

        Set-Location '/'
        Assert-GbtSame
    }

    It 'git car' {
        Push-Location (Join-Path $TestDrive 'work')

        & git init -q --bare -b main remote
        & git init -q -b main repo
        Set-Location repo

        $g = @('-c', 'user.name=test', '-c', 'user.email=test@example.com')

        'a', 'b', 'c', 'd', 's' | ForEach-Object { Set-Content $_ $_ }
        & git add .
        & git @g commit -q -m init
        & git remote add origin ../remote
        & git push -q -u origin main 2>$null
        Add-Content a x
        & git @g commit -q -a -m second
        Add-Content s z
        & git @g stash -q
        Add-Content a y
        & git rm -q b
        & git mv c c2
        Set-Content n new
        & git add n
        Add-Content d m
        Set-Content u1 ''
        Set-Content u2 ''

        $Env:GBT_CARS = 'git'
        Assert-GbtSame

        $Env:GBT_CAR_GIT_FORMAT = ' {{ Icon }} {{ Head }} {{ Status }}{{ StatusAdded }}{{ StatusCopied }}{{ StatusDeleted }}{{ StatusIgnored }}{{ StatusModified }}{{ StatusRenamed }}{{ StatusStaged }}{{ StatusUnmerged }}{{ StatusUntracked }}{{ Ahead }}{{ Behind }}{{ Stash }} '
        Assert-GbtSame

        $Env:GBT_CAR_GIT_STATUS_UNTRACKED_FORMAT = '{{ StatusUntrackedSymbol }}{{ StatusUntrackedCount }}'
        $Env:GBT_CAR_GIT_AHEAD_FORMAT = '{{ AheadSymbol }}{{ AheadCount }}'
        $Env:GBT_CAR_GIT_STASH_FORMAT = '{{ StashSymbol }}{{ StashCount }}'
        $Env:GBT_CAR_GIT_STATUS_UNTRACKED_COUNT_FM = 'bold'
        Assert-GbtSame

        & git @g stash -q
        Assert-GbtSame

        & git checkout -q --detach
        Assert-GbtSame

        Pop-Location
    }

    It 'hostname car' {
        $Env:GBT_CARS = 'hostname'

        Assert-GbtSame

        $Env:GBT_CAR_HOSTNAME_FORMAT = '{{ Host }}'
        Assert-GbtSame
    }

    It 'os car with <_>' -ForEach (@(
            (Select-String -Path (Join-Path $PSScriptRoot '../../pkg/cars/os/main.go') -Pattern '^\s+"([a-z-]+)": +\{icon').Matches |
                ForEach-Object { $_.Groups[1].Value }
        ) + 'unknown') {
        $Env:GBT_CARS = 'os'
        $Env:GBT_CAR_OS_NAME = $_

        Assert-GbtSame
    }

    It 'os car with the detected OS' {
        $Env:GBT_CARS = 'os'

        Assert-GbtSame
    }

    It 'sign car' {
        $Env:GBT_CARS = 'sign'

        Assert-GbtSame

        $Env:GBT_CAR_SIGN_USER_TEXT = '>'
        $Env:GBT_CAR_SIGN_USER_FM = 'bold'
        Assert-GbtSame
    }

    It 'custom cars' {
        $Env:GBT_CARS = 'custom, customFoo'
        $Env:GBT_CAR_CUSTOM_TEXT_CMD = 'echo "a&b"'
        $Env:GBT_CAR_CUSTOMFOO_TEXT_TEXT = 'foo'
        $Env:GBT_CAR_CUSTOMFOO_BG = 'red'
        $Env:GBT_CAR_CUSTOMFOO_FM = 'underline'

        Assert-GbtSame

        $Env:GBT_CAR_CUSTOMFOO_DISPLAY_CMD = 'echo no'
        Assert-GbtSame

        $Env:GBT_CAR_CUSTOMFOO_DISPLAY_CMD = 'echo yes'
        Assert-GbtSame
    }

    It 'time car with layout <_>' -ForEach @(
        'Mon Monday Jan January 2006 06 01 1 02 2 _2 002 __2',
        'date'
    ) {
        $Env:GBT_CARS = 'time'
        $Env:GBT_CAR_TIME_DATE_FORMAT = $_
        $Env:GBT_CAR_TIME_TIME_FORMAT = 'time'

        Assert-GbtSame
    }

    It 'exectime car with precision <_>' -ForEach @('0', '2', '4', '9') {
        $Env:GBT_CARS = 'exectime'
        $Env:GBT_CAR_EXECTIME_FORMAT = ' {{ Duration }} {{ Seconds }} {{ Time }} '
        $Env:GBT_CAR_EXECTIME_PRECISION = $_

        # Large enough to not be affected by the difference between the runs
        $now = ([DateTime]::UtcNow.Ticks - 621355968000000000) / 1e7
        $Env:GBT_CAR_EXECTIME_SECS = ($now - 3725.5).ToString([Globalization.CultureInfo]::InvariantCulture)
        $Env:GBT_CAR_EXECTIME_DURATION_TEXT = 'd'
        $Env:GBT_CAR_EXECTIME_SECONDS_TEXT = 's'
        $Env:GBT_CAR_EXECTIME_TIME_TEXT = 't'

        Assert-GbtSame
    }

    It 'pyvirtenv car' {
        $Env:GBT_CARS = 'pyvirtenv'

        Assert-GbtSame

        $Env:VIRTUAL_ENV = '/path/to/myenv'
        Assert-GbtSame
    }

    It 'aws car' {
        $Env:GBT_CARS = 'aws'
        Write-GbtFile (Join-Path $Env:HOME '.aws/config') '[default]', 'region = eu-west-1', '[profile test]', 'region = eu-west-2'

        Assert-GbtSame

        $Env:AWS_PROFILE = 'test'
        Assert-GbtSame

        $Env:AWS_DEFAULT_REGION = 'us-east-1'
        Assert-GbtSame
    }

    It 'gcp car' {
        $Env:GBT_CARS = 'gcp'
        $Env:GBT_CAR_GCP_FORMAT = ' {{ Icon }} {{ Config }} {{ Account }} {{ Project }} '
        Write-GbtFile (Join-Path $Env:HOME '.config/gcloud/active_config') 'test'
        Write-GbtFile (Join-Path $Env:HOME '.config/gcloud/configurations/config_test') '[core]', 'account = me@example.com', 'project = my-project'

        Assert-GbtSame

        $Env:GBT_CAR_GCP_PROJECT_ALIASES = 'other=o, my-project=mine'
        Assert-GbtSame

        $cred = Join-Path $TestDrive 'cred.json'
        Write-GbtFile $cred '{"client_email": "sa@example.com"}'
        $Env:CLOUDSDK_AUTH_CREDENTIAL_FILE_OVERRIDE = $cred
        Assert-GbtSame
    }

    It 'azure car' {
        $Env:GBT_CARS = 'azure'
        $Env:GBT_CAR_AZURE_FORMAT = ' {{ Icon }} {{ Cloud }} {{ Subscription }} {{ UserName }} {{ UserType }} {{ State }} {{ DefaultsGroup }} '
        Write-GbtFile (Join-Path $Env:HOME '.azure/config') '[cloud]', 'name = AzureCloud', '[defaults]', 'group = my-rg'
        Write-GbtFile (Join-Path $Env:HOME '.azure/clouds.config') '[AzureCloud]', 'subscription = 1234'
        [IO.File]::WriteAllText((Join-Path $Env:HOME '.azure/azureProfile.json'),
            [char]0xFEFF + '{"subscriptions": [{"id": "1234", "name": "My Sub", "state": "Enabled", "user": {"name": "me@example.com", "type": "user"}}]}')

        Assert-GbtSame
    }

    It 'kubectl car' -Skip:(-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
        $Env:GBT_CARS = 'kubectl'
        $Env:GBT_CAR_KUBECTL_FORMAT = ' {{ Icon }} {{ Context }} {{ Cluster }} {{ AuthInfo }} {{ Namespace }} '
        $config = Join-Path $TestDrive 'kubeconfig'
        $Env:KUBECONFIG = $config

        Assert-GbtSame

        Write-GbtFile $config 'apiVersion: v1', 'kind: Config', 'current-context: ctx',
        'contexts:', '- name: ctx', '  context:', '    cluster: c1', '    user: u1', '    namespace: ns1',
        '- name: other', '  context:', '    cluster: c2', '    user: u2',
        'clusters: []', 'users: []'
        Assert-GbtSame

        Write-GbtFile $config 'apiVersion: v1', 'kind: Config', 'current-context: other',
        'contexts:', '- name: other', '  context:', '    cluster: c2', '    user: u2'
        Assert-GbtSame
    }

    It 'separators, wrapping and beginning' {
        $Env:GBT_CARS = 'customA, customB, customC'
        $Env:GBT_CAR_CUSTOMA_TEXT_TEXT = 'a'
        $Env:GBT_CAR_CUSTOMB_TEXT_TEXT = 'b'
        $Env:GBT_CAR_CUSTOMB_BG = 'red'
        $Env:GBT_CAR_CUSTOMC_TEXT_TEXT = 'c'
        $Env:GBT_CAR_CUSTOMC_WRAP = '1'
        $Env:GBT_BEGINNING_TEXT = '>'
        $Env:GBT_BEGINNING_BG = 'blue'

        Assert-GbtSame

        $Env:GBT_SEPARATOR = '|'
        $Env:GBT_SEPARATOR_BG = 'yellow'
        $Env:GBT_SEPARATOR_FM = 'bold'
        Assert-GbtSame

        $Env:GBT_CAR_CUSTOMB_SEP = '>'
        $Env:GBT_CAR_CUSTOMB_SEP_FG = 'red'
        $Env:GBT_CAR_CUSTOMB_DISPLAY = '0'
        Assert-GbtSame
    }

    It 'right prompt' {
        $Env:GBT_RCARS = 'customA, customB'
        $Env:GBT_CAR_CUSTOMA_TEXT_TEXT = 'a'
        $Env:GBT_CAR_CUSTOMB_TEXT_TEXT = 'b'

        Assert-GbtSame @('-right') @{ Right = $true }

        $Env:GBT_RSEPARATOR = '<'
        Assert-GbtSame @('-right') @{ Right = $true }
    }

    It 'colors and formats' {
        $Env:GBT_CARS = 'custom'
        $Env:GBT_CAR_CUSTOM_FORMAT = ' {{ Text }} x '
        $Env:GBT_CAR_CUSTOM_TEXT_TEXT = 't'

        foreach ($color in 'default', 'black', 'red', 'light_gray', 'white', 'Red', '123', '5', '10;20;30', 'unknown') {
            $Env:GBT_CAR_CUSTOM_BG = $color
            $Env:GBT_CAR_CUSTOM_TEXT_FG = $color
            Assert-GbtSame
        }

        foreach ($fm in 'none', 'normal', 'bold', 'dim', 'underline', 'blink', 'invert', 'hide', 'strikeout', 'bold,underline') {
            $Env:GBT_CAR_CUSTOM_FM = $fm
            $Env:GBT_CAR_CUSTOM_TEXT_FM = $fm
            Assert-GbtSame
        }

        $Env:GBT_FORCE_HIGHER_COLORS = '0'
        $Env:GBT_CAR_CUSTOM_BG = 'red'
        Assert-GbtSame
    }

    It 'config file' {
        $config = Join-Path $TestDrive 'config.yaml'
        Write-GbtFile $config 'cars: [customA, dir]', 'car:', '  customA:', '    text:', "      text: it's", '    fm: bold'
        $Env:GBT_CONFIG = $config

        # Load the config via the Go binary like GbtLoadConfig does
        Invoke-Expression (Invoke-GbtProcess $script:GoGbt @('-export', 'pwsh'))

        Assert-GbtSame
    }
}
