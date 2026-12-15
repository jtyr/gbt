# Forwarding of the prompt to remote shells (SSH, Vagrant, Docker, Kubectl,
# ...) for PowerShell. The remote side always runs Bash so the same sources as
# for the Bash forwarding (sources/gbts/cmd/local.sh) are sent there. Load it
# in the PowerShell profile:
#
#   . "$Env:GBT__HOME/sources/gbts/cmd/local.ps1"

if (-not $Env:GBT__HOME) {
    $Env:GBT__HOME = (Resolve-Path (Join-Path $PSScriptRoot '../../..')).Path
}

# Returns the value of the env var or the fallback if it's not set or empty.
function GbtFwdSetting([string]$Name, [string]$Fallback) {
    $val = [Environment]::GetEnvironmentVariable($Name)

    if ($val) {
        return $val
    }

    return $Fallback
}

# Splits the comma-separated list into lower-case items.
function GbtFwdList([string]$Value) {
    return @($Value.ToLower() -split '[,\s]+' | Where-Object { $_ -ne '' })
}

# Returns true if running on Windows.
function GbtFwdIsWindows {
    return ($PSVersionTable.PSVersion.Major -lt 6) -or $IsWindows
}

# Returns the path of the executable ignoring aliases and functions.
function GbtFwdWhich([string]$Prog) {
    $cmd = Get-Command $Prog -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1

    if (-not $cmd) {
        Write-Error "ERROR: '$Prog' not found"
        return $null
    }

    return $cmd.Source
}

$script:GbtFwdDefaultPlugins = 'docker,gssh,kubectl,mysql,screen,ssh,su,sudo,vagrant'
$script:GbtFwdPluginsRemote = GbtFwdList (GbtFwdSetting 'GBT__PLUGINS_REMOTE' $script:GbtFwdDefaultPlugins)
$script:GbtFwdCarsRemote = GbtFwdList (GbtFwdSetting 'GBT__CARS_REMOTE' 'dir,git,hostname,os,sign,status,time')

if (GbtFwdIsWindows) {
    # su, sudo and screen start a local Bash
    $script:GbtFwdDefaultPlugins = 'docker,gssh,kubectl,mysql,ssh,vagrant'
}

$script:GbtFwdPluginsLocal = GbtFwdList (GbtFwdSetting 'GBT__PLUGINS_LOCAL' $script:GbtFwdDefaultPlugins)

$script:GbtFwdAliases = @{}

foreach ($plugin in 'docker', 'gssh', 'kubectl', 'mysql', 'screen', 'ssh', 'su', 'sudo', 'vagrant') {
    $script:GbtFwdAliases[$plugin] = GbtFwdSetting "GBT__$($plugin.ToUpper())_ALIAS" $plugin
}

# Returns the value of the setting with the default from
# sources/gbts/cmd/_common.sh.
function GbtFwdConf([string]$Name) {
    $defaults = @{
        GBT__SOURCE_MD5_CUT_LOCAL  = '1'
        GBT__SOURCE_MD5_CUT_REMOTE = '1'
        GBT__SOURCE_MD5_REMOTE     = 'md5sum'
        GBT__SOURCE_BASE64         = 'base64'
        GBT__SOURCE_BASE64_DEC     = '-di'
        GBT__SOURCE_DECOMPRESS     = 'gzip -qd'
        GBT__CONF_MODE             = '0644'
        GBT__CONF_BASH_MODE        = '0755'
    }

    if ($Name -eq 'GBT__CONF_SBIN_PATH') {
        # Can be set to an empty string to disable it
        $val = [Environment]::GetEnvironmentVariable($Name)

        if ($null -eq $val) {
            return '/sbin:/usr/sbin:/usr/local/sbin'
        }

        return $val
    }

    return GbtFwdSetting $Name $defaults[$Name]
}

# Returns the content of the file with Unix line endings.
function GbtFwdCat([string]$Path) {
    return [IO.File]::ReadAllText($Path).Replace("`r`n", "`n")
}

# Minimizes the Bash code the same way as the default GBT__SOURCE_MINIMIZE.
function GbtFwdMinimize([string]$Code) {
    $out = New-Object System.Text.StringBuilder

    foreach ($line in $Code.Split("`n")) {
        if ($line -cmatch '^ *#' -or $line -cmatch '^ *$') {
            continue
        }

        $line = $line -creplace '^ +', '' -creplace 'default([A-Z])', 'd$1' -creplace 'model-', 'm-' -creplace ' {2,}', ' '

        [void]$out.Append($line).Append("`n")
    }

    return $out.ToString()
}

# Returns the sources for the remote side. It's the same as gbt__get_sources
# from sources/gbts/cmd/local/_common.sh.
function GbtFwdGetSources([string]$Conf) {
    $src = Join-Path $Env:GBT__HOME 'sources'
    $gbts = Join-Path $src 'gbts'
    $remote = $script:GbtFwdPluginsRemote
    $b = New-Object System.Text.StringBuilder

    [void]$b.Append("export GBT__CONF='$Conf'`n")
    [void]$b.Append("export GBT__CONF_SBIN_PATH='$(GbtFwdConf 'GBT__CONF_SBIN_PATH')'`n")

    foreach ($f in 'cmd/_common.sh', 'cmd/remote/_common.sh', 'car/_common.sh') {
        [void]$b.Append((GbtFwdCat (Join-Path $gbts $f)))
    }

    # Automatic aliases
    if ((GbtFwdSetting 'GBT__AUTO_ALIASES' '1') -eq '1') {
        foreach ($plugin in $remote) {
            [void]$b.Append("alias $(GbtFwdSetting "GBT__$($plugin.ToUpper())_ALIAS" $plugin)='gbt_$plugin'`n")
        }

        if ($Env:GBT__UNALIAS_REMOTE) {
            [void]$b.Append("unalias $Env:GBT__UNALIAS_REMOTE 2>/dev/null`n")
        }
    }

    if ($remote -contains 'ssh') {
        [void]$b.Append((GbtFwdCat (Join-Path $gbts 'cmd/_common_ssh.sh')))
    }

    if ($remote -contains 'vagrant') {
        [void]$b.Append((GbtFwdCat (Join-Path $gbts 'cmd/_common_vagrant.sh')))
    }

    # Preserve modes
    if ((GbtFwdConf 'GBT__CONF_MODE') -ne '0600') {
        [void]$b.Append("export GBT__CONF_MODE='$(GbtFwdConf 'GBT__CONF_MODE')'`n")
    }

    if ((GbtFwdConf 'GBT__CONF_BASH_MODE') -ne '0755') {
        [void]$b.Append("export GBT__CONF_BASH_MODE='$(GbtFwdConf 'GBT__CONF_BASH_MODE')'`n")
    }

    # Allow to override default list of cars defined in the theme
    foreach ($name in 'GBT__THEME_REMOTE_CARS', 'GBT__THEME_MYSQL_CARS') {
        $val = [Environment]::GetEnvironmentVariable($name)

        if ($val) {
            [void]$b.Append("export $name='$val'`n")
        }
    }

    # Security on the remote site
    if (-not $Env:GBT__SOURCE_SEC_DISABLE) {
        [void]$b.Append("export GBT__SOURCE_MD5_CUT_REMOTE=`"`${GBT__SOURCE_MD5_CUT_LOCAL:-$(GbtFwdConf 'GBT__SOURCE_MD5_CUT_REMOTE')}`"`n")
        [void]$b.Append("export GBT__SOURCE_MD5_REMOTE=`"`${GBT__SOURCE_MD5_LOCAL:-$(GbtFwdConf 'GBT__SOURCE_MD5_REMOTE')}`"`n")
    } else {
        [void]$b.Append("export GBT__SOURCE_SEC_DISABLE=1`n")
    }

    foreach ($plugin in $remote) {
        $f = Join-Path $gbts "cmd/remote/$plugin.sh"

        if (Test-Path -LiteralPath $f -PathType Leaf) {
            [void]$b.Append((GbtFwdCat $f))
        }
    }

    foreach ($car in $script:GbtFwdCarsRemote) {
        if ($car -eq 'exectime') {
            [void]$b.Append((GbtFwdCat (Join-Path $src 'exectime/bash.sh')))
        }

        if ($car.StartsWith('custom')) {
            $car = 'custom'
        }

        $f = Join-Path $gbts "car/$car.sh"

        if (Test-Path -LiteralPath $f -PathType Leaf) {
            [void]$b.Append((GbtFwdCat $f))
        }
    }

    foreach ($theme in 'ssh', 'mysql') {
        if ($remote -contains $theme) {
            $upper = $theme.ToUpper()
            $name = GbtFwdSetting "GBT__THEME_${upper}_NAME" 'default'
            $file = GbtFwdSetting "GBT__THEME_$upper" (Join-Path $gbts "theme/$theme/$name.sh")

            [void]$b.Append("function gbt__${theme}_theme() {`n")
            [void]$b.Append((GbtFwdCat $file))
            [void]$b.Append("}`n")
        }
    }

    if ($remote -contains 'ssh' -and $Env:GBT__THEME_SSH_CARS) {
        [void]$b.Append("export GBT__THEME_SSH_CARS='$Env:GBT__THEME_SSH_CARS'`n")
    }

    # Remote aliases (e.g. Set-Alias gbt___sudo gbt_sudo)
    foreach ($a in Get-Alias -Name 'gbt___*' -ErrorAction SilentlyContinue | Sort-Object Name) {
        [void]$b.Append("alias $($a.Name.Substring(6))='$($a.Definition)'`n")
    }

    [void]$b.Append("PS1='`$(GbtMain `$?)'`n")

    $ret = GbtFwdMinimize $b.ToString()

    # Settings from the local config file (not minimized to keep the values)
    if ((GbtFwdSetting 'GBT__SOURCE_CONFIG' '1') -eq '1') {
        $gbt = Get-Command gbt -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1

        if ($gbt) {
            $config = & $gbt.Source -export bash 2>$null | Out-String

            if ($LASTEXITCODE -eq 0 -and $config) {
                $ret += $config.Replace("`r`n", "`n")
            }
        }
    }

    return $ret
}

# Returns the MD5 sum of the text.
function GbtFwdMd5([string]$Text) {
    $md5 = [Security.Cryptography.MD5]::Create()
    $hash = $md5.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text))

    return -join ($hash | ForEach-Object { $_.ToString('x2') })
}

# Returns the text compressed by gzip and encoded by base64.
function GbtFwdCompress([string]$Text) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($Text)
    $ms = New-Object IO.MemoryStream
    $gz = New-Object IO.Compression.GZipStream($ms, [IO.Compression.CompressionLevel]::Optimal)
    $gz.Write($bytes, 0, $bytes.Length)
    $gz.Close()

    return [Convert]::ToBase64String($ms.ToArray())
}

# Writes the file with Unix line endings and without BOM.
function GbtFwdWrite([string]$Path, [string]$Text, [string]$Mode) {
    [IO.File]::WriteAllText($Path, $Text, (New-Object Text.UTF8Encoding $false))

    if (-not (GbtFwdIsWindows)) {
        & chmod $Mode $Path
    }
}

# Returns a random config file name.
function GbtFwdConfName {
    return ".gbt.$(Get-Random -Maximum 32768)"
}

# Creates the rc file in the local temp directory and returns its path. The
# remote path is always in /tmp.
function GbtFwdLocalRcfile([string]$Name) {
    $dir = '/tmp'

    if (GbtFwdIsWindows) {
        $dir = [IO.Path]::GetTempPath()
    }

    $conf = Join-Path $dir $Name
    $sources = GbtFwdGetSources "/tmp/$Name"

    if (-not $Env:GBT__SOURCE_SEC_DISABLE) {
        $md5 = GbtFwdSetting 'GBT__CONF_MD5' (GbtFwdMd5 $sources)
        $sources += "export GBT__CONF_MD5=$md5`n"
    } else {
        $sources += "export GBT__SOURCE_SEC_DISABLE=1`n"
    }

    GbtFwdWrite $conf $sources (GbtFwdConf 'GBT__CONF_MODE')
    GbtFwdWrite "$conf.bash" "#!/bin/bash`nexec -a gbt.bash bash --rcfile $conf `"`$@`"`n" (GbtFwdConf 'GBT__CONF_BASH_MODE')

    return $conf
}

# Removes the local rc files.
function GbtFwdCleanup([string]$Conf) {
    Remove-Item -LiteralPath $Conf, "$Conf.bash" -Force -ErrorAction SilentlyContinue
}

# Returns the command which sets up the prompt on the remote side. It doesn't
# contain any double quotes so it can be passed as an argument in any version
# of PowerShell.
function GbtFwdRemoteCommand {
    $name = GbtFwdConfName
    $conf = "/tmp/$name"
    $rnd = $name.Substring(5)
    $payload = GbtFwdCompress ((GbtFwdGetSources $conf) + "gbt__ssh_theme`n")
    $base64 = "$(GbtFwdConf 'GBT__SOURCE_BASE64') $(GbtFwdConf 'GBT__SOURCE_BASE64_DEC')"

    $cmd = "cat /etc/motd 2>/dev/null;`n"
    $cmd += "export GBT__CONF='$conf';`n"
    $cmd += "export GBT__CONF_BASH_MODE='$(GbtFwdConf 'GBT__CONF_BASH_MODE')';`n"
    $cmd += "function gbt__$rnd() { echo '$payload' | $base64 | $(GbtFwdConf 'GBT__SOURCE_DECOMPRESS'); };`n"

    if (-not $Env:GBT__SOURCE_SEC_DISABLE) {
        # Unquoted '[ -z ]' is true which is the same as '[ -z "" ]'
        $cmd += "export GBT__CONF_MD5=`$(gbt__$rnd | tee '$conf' | $(GbtFwdConf 'GBT__SOURCE_MD5_REMOTE') 2>/dev/null | cut -d' ' -f$(GbtFwdConf 'GBT__SOURCE_MD5_CUT_REMOTE') 2>/dev/null);`n"
        $cmd += "echo '[ -z `$GBT__CONF_MD5 ] && export GBT__CONF_MD5='`$GBT__CONF_MD5' || true' >> '$conf';`n"
    } else {
        $cmd += "gbt__$rnd > '$conf';`n"
    }

    $cmd += "chmod '$(GbtFwdConf 'GBT__CONF_MODE')' '$conf';`n"
    $cmd += "exec -a gbt.bash bash --rcfile '$conf'"

    return $cmd
}

# Returns true if the SSH arguments contain a remote command (port of
# gbt__is_ssh_command).
function GbtFwdIsSshCommand([string[]]$Arguments) {
    $i = 0

    while ($i -lt $Arguments.Count) {
        $arg = $Arguments[$i]

        if ($arg.StartsWith('-')) {
            # Option with an argument
            if ($arg.Length -gt 1 -and 'BbcDEeFIiJLlmOopQRSWw'.Contains($arg.Substring(1))) {
                $i++
            }

            $i++
        } else {
            return ($i + 1) -lt $Arguments.Count
        }
    }

    return $true
}

# Returns true if the last argument is a host which should be ignored.
function GbtFwdIsIgnored([string[]]$Arguments) {
    $ignore = @()

    if ($null -ne $global:GBT__SSH_IGNORE) {
        $ignore = @($global:GBT__SSH_IGNORE)
    } elseif ($Env:GBT__SSH_IGNORE) {
        $ignore = $Env:GBT__SSH_IGNORE -split '[,\s]+'
    }

    return $Arguments.Count -gt 0 -and $ignore -contains $Arguments[-1]
}

function gbt_ssh {
    $bin = GbtFwdWhich 'ssh'

    if (-not $bin) {
        return
    }

    if ((GbtFwdIsIgnored $args) -or (GbtFwdIsSshCommand $args)) {
        & $bin @args
    } else {
        & $bin -t @args (GbtFwdRemoteCommand)
    }
}

function gbt_gssh {
    $bin = GbtFwdWhich 'gcloud'

    if (-not $bin) {
        return
    }

    if ((GbtFwdIsIgnored $args) -or (GbtFwdIsSshCommand $args)) {
        & $bin compute ssh @args
    } else {
        & $bin compute ssh @args '--ssh-flag=-t' '--' (GbtFwdRemoteCommand)
    }
}

function gbt_vagrant {
    $bin = GbtFwdWhich 'vagrant'

    if (-not $bin) {
        return
    }

    if ($args.Count -gt 0 -and $args[0] -eq 'ssh' -and -not ($args -contains '-c' -or $args -contains '--command')) {
        $rest = @($args | Select-Object -Skip 1)

        & $bin ssh --command (GbtFwdRemoteCommand) @rest
    } else {
        & $bin @args
    }
}

# Runs a shell with the prompt in a container or a pod.
function GbtFwdContainerShell([string]$Bin, [string[]]$Arguments, [string]$Kind) {
    $id = $Arguments[-1]
    $opts = @()

    if ($Arguments.Count -gt 2) {
        $opts = $Arguments[1..($Arguments.Count - 2)]
    }

    $name = GbtFwdConfName
    $conf = GbtFwdLocalRcfile $name
    $remote = "/tmp/$name"
    $shell = "exec -a gbt.bash bash --rcfile $remote"

    try {
        if ($Kind -eq 'docker') {
            & $Bin cp $conf "${id}:$remote"
            & $Bin exec @opts -it $id bash -c $shell
            & $Bin exec @opts -it -u root $id rm -f $remote "$remote.bash"
        } else {
            & $Bin cp @opts $conf "${id}:$remote"
            & $Bin exec @opts -it $id -- bash -c $shell
            & $Bin exec @opts -it $id -- rm -f $remote "$remote.bash"
        }
    } finally {
        GbtFwdCleanup $conf
    }
}

function gbt_docker {
    $bin = GbtFwdWhich 'docker'

    if (-not $bin) {
        return
    }

    if ($args.Count -gt 0 -and $args[0] -eq 'shell') {
        GbtFwdContainerShell $bin $args 'docker'
    } else {
        & $bin @args
    }
}

function gbt_kubectl {
    $bin = GbtFwdWhich 'kubectl'

    if (-not $bin) {
        return
    }

    if ($args.Count -gt 0 -and $args[0] -eq 'shell') {
        GbtFwdContainerShell $bin $args 'kubectl'
    } else {
        & $bin @args
    }
}

function gbt_mysql {
    $bin = GbtFwdWhich 'mysql'

    if (-not $bin) {
        return
    }

    if (-not (Get-Command GbtMain -CommandType Function -ErrorAction SilentlyContinue)) {
        . (Join-Path $Env:GBT__HOME 'sources/gbts/gbts.ps1')
    }

    $name = GbtFwdSetting 'GBT__THEME_MYSQL_NAME' 'default'
    $theme = GbtFwdSetting 'GBT__THEME_MYSQL_PS' (Join-Path $Env:GBT__HOME "sources/gbts/theme/mysql/$name.ps1")

    # The theme changes the env vars so restore them after the prompt is
    # generated
    $saved = @{}

    foreach ($var in Get-ChildItem Env: | Where-Object { $_.Name -like 'GBT_*' }) {
        $saved[$var.Name] = $var.Value
    }

    try {
        . $theme
        $prompt = GbtMain
    } finally {
        foreach ($var in Get-ChildItem Env: | Where-Object { $_.Name -like 'GBT_*' }) {
            if (-not $saved.ContainsKey($var.Name)) {
                Remove-Item "Env:$($var.Name)"
            }
        }

        foreach ($k in $saved.Keys) {
            [Environment]::SetEnvironmentVariable($k, $saved[$k])
        }
    }

    & $bin --prompt $prompt @args
}

# Runs the command with the shell which loads the prompt.
function GbtFwdLocalShell([scriptblock]$Command) {
    $conf = GbtFwdLocalRcfile (GbtFwdConfName)

    try {
        & $Command "$conf.bash"
    } finally {
        GbtFwdCleanup $conf
    }
}

function gbt_su {
    $bin = GbtFwdWhich 'su'

    if ($bin) {
        $rest = $args
        GbtFwdLocalShell { param($shell) & $bin -s $shell @rest }
    }
}

function gbt_sudo {
    $sudo = GbtFwdWhich 'sudo'
    $su = GbtFwdWhich 'su'

    if (-not $sudo -or -not $su) {
        return
    }

    if ($args.Count -gt 0 -and ($args[0] -eq 'su' -or $args -contains '-i')) {
        $rest = @($args | Select-Object -Skip 1)
        GbtFwdLocalShell { param($shell) & $sudo $su -s $shell @rest }
    } else {
        & $sudo @args
    }
}

function gbt_screen {
    $bin = GbtFwdWhich 'screen'

    if ($bin) {
        $rest = $args
        GbtFwdLocalShell { param($shell) & $bin -U -s $shell -t bash @rest }
    }
}

if ((GbtFwdSetting 'GBT__AUTO_ALIASES' '1') -eq '1') {
    foreach ($plugin in $script:GbtFwdPluginsLocal) {
        if ($script:GbtFwdAliases.ContainsKey($plugin)) {
            Set-Alias -Name $script:GbtFwdAliases[$plugin] -Value "gbt_$plugin" -Scope Global
        }
    }
}
