# Core of the PowerShell implementation of GBT. It's a port of the Go
# implementation (pkg/core/car and cmd/gbt) and works in PowerShell 5.1+.

$script:GbtColors = @{
    'black'         = '0'
    'red'           = '1'
    'green'         = '2'
    'yellow'        = '3'
    'blue'          = '4'
    'magenta'       = '5'
    'cyan'          = '6'
    'light_gray'    = '7'
    'dark_gray'     = '8'
    'light_red'     = '9'
    'light_green'   = '10'
    'light_yellow'  = '11'
    'light_blue'    = '12'
    'light_magenta' = '13'
    'light_cyan'    = '14'
    'white'         = '15'
}

$script:GbtHigherColors = @{
    'black'         = '16'
    'red'           = '124'
    'green'         = '34'
    'yellow'        = '100'
    'blue'          = '19'
    'magenta'       = '90'
    'cyan'          = '30'
    'light_gray'    = '248'
    'dark_gray'     = '240'
    'light_red'     = '196'
    'light_green'   = '46'
    'light_yellow'  = '226'
    'light_blue'    = '63'
    'light_magenta' = '201'
    'light_cyan'    = '51'
    'white'         = '231'
}

# Character which marks an unset value in the models
$script:GbtUnset = [string][char]0

# Returns the value of the setting or the fallback if it's not set.
function GbtSetting([string]$Name, $Fallback) {
    $val = [Environment]::GetEnvironmentVariable($Name)

    if ($null -ne $val) {
        return $val
    }

    return $Fallback
}

# Returns true if the value means true.
function GbtIsTrue([string]$Value) {
    return @('true', 'True', 'TRUE', 'yes', 'Yes', 'YES', '1') -ccontains $Value
}

# Returns the boolean value of the setting.
function GbtSettingBool([string]$Name, [bool]$Fallback) {
    $val = [Environment]::GetEnvironmentVariable($Name)

    if ($null -ne $val) {
        return (GbtIsTrue $val)
    }

    return $Fallback
}

# Returns the integer value of the setting.
function GbtSettingInt([string]$Name, [int]$Fallback) {
    $val = [Environment]::GetEnvironmentVariable($Name)
    $ret = 0

    if ($null -ne $val -and [int]::TryParse($val, [ref]$ret)) {
        return $ret
    }

    return $Fallback
}

# Returns the float value of the setting.
function GbtSettingFloat([string]$Name, [double]$Fallback) {
    $val = [Environment]::GetEnvironmentVariable($Name)
    $ret = 0.0

    if ($null -ne $val -and [double]::TryParse($val, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$ret)) {
        return $ret
    }

    return $Fallback
}

# Returns the user's home directory.
function GbtHomeDir {
    foreach ($name in 'HOME', 'USERPROFILE') {
        $val = [Environment]::GetEnvironmentVariable($name)

        if ($val) {
            return $val
        }
    }

    return [Environment]::GetFolderPath('UserProfile')
}

# Returns the last element of the path like the Go path.Base.
function GbtBaseName([string]$Path) {
    if ($Path -eq '') {
        return '.'
    }

    $Path = $Path.TrimEnd('/')

    if ($Path -eq '') {
        return '/'
    }

    return $Path.Substring($Path.LastIndexOf('/') + 1)
}

# Returns true if running on Windows.
function GbtIsWindows {
    return ($PSVersionTable.PSVersion.Major -lt 6) -or $IsWindows
}

# Runs the command and returns its exit code and the trimmed output.
function GbtRun([string]$Command, [string[]]$Arguments) {
    $out = ''
    $rc = 0

    try {
        $out = (& $Command @Arguments 2>$null | Out-String).Trim()
        $rc = $LASTEXITCODE

        if ($null -eq $rc) {
            $rc = 0
        }
    } catch {
        $rc = 1
    }

    return @{ Rc = $rc; Out = $out }
}

# Returns the value of the key from the section of an INI file.
function GbtIniValue([string]$File, [string]$Section, [string]$Key) {
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) {
        return ''
    }

    $inSection = $false

    foreach ($line in [IO.File]::ReadAllLines($File)) {
        if ($line -match '^\s*\[(.*)\]\s*$') {
            $inSection = $Matches[1] -eq $Section
        } elseif ($inSection -and $line -match '^\s*([^=]*[^=\s])\s*=\s*(.*)$' -and $Matches[1] -eq $Key) {
            return $Matches[2].TrimEnd()
        }
    }

    return ''
}

# Returns the shell used to decorate the escape sequences.
function GbtShell {
    $shell = GbtSetting 'GBT_SHELL' $null

    if ($null -eq $shell) {
        # The PowerShell prompt doesn't need any decoration
        return 'plain'
    }

    return $shell
}

# Decorates the escape sequence with the shell-specific closure.
function GbtDecorateShell([string]$Seq, [string]$Shell) {
    if ($Seq -eq '') {
        return ''
    }

    switch ($Shell) {
        'zsh' { return "%{$Seq%}" }
        '_bash' { return "\[$Seq\]" }
        { $_ -in 'plain', 'pwsh', 'powershell' } { return $Seq }
        default { return "$([char]1)$Seq$([char]2)" }
    }
}

# Returns the escape character for the shell.
function GbtEsc([string]$Shell) {
    if ($Shell -eq '_bash') {
        return '\e'
    }

    return [string][char]27
}

# Returns the color sequence of the color name or code.
function GbtGetColor([string]$Name, [bool]$IsFg) {
    $kind = '4'

    if ($IsFg) {
        $kind = '3'
    }

    $shell = GbtShell
    $esc = GbtEsc $shell
    $forceHigherColors = GbtSettingBool 'GBT_FORCE_HIGHER_COLORS' $true

    if ($Name -ceq 'RESETALL') {
        $seq = "$esc[0m"
    } elseif ($Name -ceq 'default') {
        $seq = "$esc[${kind}9m"
    } elseif ($script:GbtColors.ContainsKey($Name) -and $Name -cmatch '^[a-z_]+$') {
        $val = $script:GbtColors[$Name]

        if ($forceHigherColors) {
            $val = $script:GbtHigherColors[$Name]
        }

        $seq = "$esc[${kind}8;5;${val}m"
    } elseif ($Name -match '^\d{1,3}$') {
        $val = $Name

        if ($forceHigherColors) {
            foreach ($k in $script:GbtColors.Keys) {
                if ($script:GbtColors[$k] -eq $Name) {
                    $val = $script:GbtHigherColors[$k]
                }
            }
        }

        $seq = "$esc[${kind}8;5;${val}m"
    } elseif ($Name -match '^\d{1,3};\d{1,3};\d{1,3}$') {
        $seq = "$esc[${kind}8;2;${Name}m"
    } else {
        $seq = "$esc[${kind}9m"
    }

    return GbtDecorateShell $seq $shell
}

# Returns the formatting sequence of the formatting names.
function GbtGetFormat([string]$Name, [bool]$End) {
    $kind = ''

    if ($End) {
        $kind = '2'
    }

    $shell = GbtShell
    $esc = GbtEsc $shell
    $seq = ''

    if ($Name.Contains('normal')) {
        $seq += "$esc[0m"
    }

    if ($Name.Contains('bold')) {
        if ($End) {
            $seq += "$esc[22m"
        } else {
            $seq += "$esc[${kind}1m"
        }
    }

    if ($Name.Contains('dim')) {
        $seq += "$esc[${kind}2m"
    }

    if ($Name.Contains('underline')) {
        $seq += "$esc[${kind}4m"
    }

    if ($Name.Contains('blink')) {
        $seq += "$esc[${kind}5m"
    }

    if ($Name.Contains('invert')) {
        $seq += "$esc[${kind}7m"
    }

    if ($Name.Contains('hide')) {
        $seq += "$esc[${kind}8m"
    }

    if ($Name.Contains('strikeout')) {
        $seq += "$esc[${kind}9m"
    }

    return GbtDecorateShell $seq $shell
}

# Decorates the element of the car with its colors and formatting. The
# formatting of the root element isn't ended as it applies to the text which
# follows it.
function GbtDecorateElement($Car, [string]$Element, [string]$Bg, [string]$Fg, [string]$Fm, [string]$Text) {
    $fmEnd = ''

    if ($Element -ne '') {
        $e = $Car.Model[$Element]

        if ($Element -ne 'root') {
            $Text = $e.Text
        } else {
            $Text = ''
        }

        $Bg = GbtGetColor $e.Bg $false
        $Fg = GbtGetColor $e.Fg $true
        $Fm = GbtGetFormat $e.Fm $false

        if ($Fm -ne '') {
            if ($Element -ne 'root') {
                $fmEnd = GbtGetFormat $e.Fm $true
            }
        }
    }

    return "$Bg$Fg$Fm$Text$fmEnd"
}

# Returns the sequence which ends the root formatting.
function GbtRootFormatEnd($Car) {
    $fm = $Car.Model['root'].Fm

    if ((GbtGetFormat $fm $false) -eq '') {
        return ''
    }

    return GbtGetFormat $fm $true
}

# Replaces all the templating elements of the car.
function GbtFormatCar($Car) {
    if (-not $Car.Display) {
        return ''
    }

    $text = (GbtDecorateElement $Car 'root' '' '' '' '') + $Car.Model['root'].Text
    $re = [regex]'{{\s*(\w+)\s*}}'

    for ($i = 0; $i -lt 10; $i++) {
        if (-not $re.IsMatch($text)) {
            break
        }

        $text = $re.Replace($text, {
                param($m)

                $name = $m.Groups[1].Value

                if (-not $Car.Model.ContainsKey($name)) {
                    return $m.Value
                }

                # End the root formatting so it doesn't apply to the element
                # and start it again after the element.
                return (GbtRootFormatEnd $Car) +
                (GbtDecorateElement $Car $name '' '' '' '') +
                (GbtDecorateElement $Car 'root' '' '' '' '')
            })
    }

    return $text + (GbtRootFormatEnd $Car)
}

# Creates the car object.
function GbtNewCar($Model, [bool]$Display, [bool]$Wrap) {
    return @{
        Model   = $Model
        Display = $Display
        Wrap    = $Wrap
    }
}

# Returns the car by its name.
function GbtGetCar([string]$Name, [string]$Status) {
    $name = $Name.Trim()
    $lower = $name.ToLower()

    if ($lower.StartsWith('custom')) {
        return GbtCarCustom $name.Substring(6)
    }

    switch ($lower) {
        'aws' { return GbtCarAws }
        'azure' { return GbtCarAzure }
        'dir' { return GbtCarDir }
        'exectime' { return GbtCarExectime }
        'gcp' { return GbtCarGcp }
        'git' { return GbtCarGit }
        'hostname' { return GbtCarHostname }
        'kubectl' { return GbtCarKubectl }
        'os' { return GbtCarOs }
        'pyvirtenv' { return GbtCarPyvirtenv }
        'sign' { return GbtCarSign }
        'status' { return GbtCarStatus $Status }
        'time' { return GbtCarTime }
    }

    return $null
}

# Returns the prompt.
function GbtMain {
    param(
        # Exit code of the last command
        [string]$Status,
        # Compose the right hand side prompt
        [switch]$Right
    )

    $out = New-Object System.Text.StringBuilder
    $prevBg = $script:GbtUnset
    $prevDisplay = $true
    $fakeCar = @{ Model = @{} }

    $defaultSeparator = GbtSetting 'GBT_SEPARATOR' ([string][char]0xE0B0)
    $cars = GbtSetting 'GBT_CARS' 'Status, Os, Hostname, Dir, Git, Sign'

    if ($Right) {
        $defaultSeparator = GbtSetting 'GBT_RSEPARATOR' ([string][char]0xE0B2)
        $cars = GbtSetting 'GBT_RCARS' 'Time'
    }

    $beginning = GbtSetting 'GBT_BEGINNING_TEXT' ''

    if (-not $Right -and $beginning -ne '') {
        [void]$out.Append((GbtDecorateElement $fakeCar '' `
            (GbtGetColor (GbtSetting 'GBT_BEGINNING_BG' 'default') $false) `
            (GbtGetColor (GbtSetting 'GBT_BEGINNING_FG' 'default') $true) `
            (GbtGetFormat (GbtSetting 'GBT_BEGINNING_FM' 'none') $false) `
                $beginning))
    }

    foreach ($name in $cars.Split(',')) {
        $statusArg = $null

        if ($PSBoundParameters.ContainsKey('Status') -and $Status -ne '') {
            $statusArg = $Status
        }

        $c = GbtGetCar $name $statusArg

        if ($null -eq $c -or -not $c.Display) {
            continue
        }

        $sep = $c.Model['Sep']
        $separator = $defaultSeparator

        if ($sep.Text -ne $script:GbtUnset) {
            $separator = $sep.Text
        }

        [void]$out.Append((GbtGetColor 'RESETALL' $false))

        if ($prevBg -ne $script:GbtUnset -and $prevDisplay) {
            $bg = GbtGetColor $c.Model['root'].Bg $false
            $fg = GbtGetColor $c.Model['root'].Bg $true
            $fm = ''

            if ($c.Wrap) {
                $bg = GbtGetColor 'default' $false
                $fg = GbtGetColor 'default' $true
            }

            if ($Right) {
                $bg = GbtGetColor $prevBg $false
            } else {
                $fg = GbtGetColor $prevBg $true
            }

            if ($sep.Bg -ne $script:GbtUnset) {
                $bg = GbtGetColor $sep.Bg $false
            }

            if ($sep.Fg -ne $script:GbtUnset) {
                $fg = GbtGetColor $sep.Fg $true
            }

            if ($sep.Fm -ne $script:GbtUnset) {
                $fm = GbtGetFormat $sep.Fm $false
            }

            [void]$out.Append((GbtDecorateElement $c '' $bg $fg $fm $separator))

            if ($c.Wrap) {
                [void]$out.Append("`n")
            }
        }

        $prevBg = $c.Model['root'].Bg
        $prevDisplay = $c.Display

        [void]$out.Append((GbtFormatCar $c))
    }

    [void]$out.Append((GbtGetColor 'RESETALL' $false))

    return $out.ToString()
}
