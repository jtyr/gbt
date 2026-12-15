# Time car: shows the date and time.

# Formats the time by the Go layout (e.g. 'Mon 02 Jan 15:04:05'). See
# https://pkg.go.dev/time#pkg-constants for the layout elements.
function GbtFormatTime([string]$Layout, [DateTime]$Time) {
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $months = $inv.DateTimeFormat.MonthNames
    $days = $inv.DateTimeFormat.DayNames
    $offset = [TimeZoneInfo]::Local.GetUtcOffset($Time)
    $hour12 = $Time.Hour % 12

    if ($hour12 -eq 0) {
        $hour12 = 12
    }

    # Formats the zone offset (e.g. -0700 or -07:00)
    $zone = {
        param([bool]$Iso, [bool]$Colon, [bool]$Short, [bool]$Seconds)

        if ($Iso -and $offset.Ticks -eq 0) {
            return 'Z'
        }

        $sign = '+'

        if ($offset.Ticks -lt 0) {
            $sign = '-'
        }

        $o = $offset.Duration()
        $ret = $sign + $o.Hours.ToString('00')

        if (-not $Short) {
            if ($Colon) {
                $ret += ':'
            }

            $ret += $o.Minutes.ToString('00')
        }

        if ($Seconds) {
            if ($Colon) {
                $ret += ':'
            }

            $ret += $o.Seconds.ToString('00')
        }

        return $ret
    }

    $out = New-Object System.Text.StringBuilder
    $i = 0

    while ($i -lt $Layout.Length) {
        $rest = $Layout.Substring($i)
        $text = $null
        $len = 0

        switch -CaseSensitive -Regex ($rest) {
            '^January' { $text = $months[$Time.Month - 1]; $len = 7; break }
            '^Jan' { $text = $months[$Time.Month - 1].Substring(0, 3); $len = 3; break }
            '^Monday' { $text = $days[[int]$Time.DayOfWeek]; $len = 6; break }
            '^Mon' { $text = $days[[int]$Time.DayOfWeek].Substring(0, 3); $len = 3; break }
            '^MST' { $text = & $zone $false $false $false $false; $len = 3; break }
            '^01' { $text = $Time.Month.ToString('00'); $len = 2; break }
            '^02' { $text = $Time.Day.ToString('00'); $len = 2; break }
            '^03' { $text = $hour12.ToString('00'); $len = 2; break }
            '^04' { $text = $Time.Minute.ToString('00'); $len = 2; break }
            '^05' { $text = $Time.Second.ToString('00'); $len = 2; break }
            '^06' { $text = ($Time.Year % 100).ToString('00'); $len = 2; break }
            '^002' { $text = $Time.DayOfYear.ToString('000'); $len = 3; break }
            '^15' { $text = $Time.Hour.ToString('00'); $len = 2; break }
            '^1' { $text = $Time.Month.ToString(); $len = 1; break }
            '^2006' { $text = $Time.Year.ToString(); $len = 4; break }
            '^2' { $text = $Time.Day.ToString(); $len = 1; break }
            '^_2006' { $text = '_' + $Time.Year; $len = 5; break }
            '^__2' { $text = $Time.DayOfYear.ToString().PadLeft(3); $len = 3; break }
            '^_2' { $text = $Time.Day.ToString().PadLeft(2); $len = 2; break }
            '^3' { $text = $hour12.ToString(); $len = 1; break }
            '^4' { $text = $Time.Minute.ToString(); $len = 1; break }
            '^5' { $text = $Time.Second.ToString(); $len = 1; break }
            '^PM' { $text = $Time.ToString('tt', $inv).ToUpper(); $len = 2; break }
            '^pm' { $text = $Time.ToString('tt', $inv).ToLower(); $len = 2; break }
            '^[-Z]07:00:00' { $text = & $zone ($rest[0] -eq 'Z') $true $false $true; $len = 9; break }
            '^[-Z]070000' { $text = & $zone ($rest[0] -eq 'Z') $false $false $true; $len = 7; break }
            '^[-Z]07:00' { $text = & $zone ($rest[0] -eq 'Z') $true $false $false; $len = 6; break }
            '^[-Z]0700' { $text = & $zone ($rest[0] -eq 'Z') $false $false $false; $len = 5; break }
            '^[-Z]07' { $text = & $zone ($rest[0] -eq 'Z') $false $true $false; $len = 3; break }
            '^[.,](0+|9+)(?!\d)' {
                $digits = $Matches[1]
                $frac = ($Time.Ticks % 10000000).ToString('0000000') + '00'
                $text = $frac.Substring(0, [math]::Min($digits.Length, 9))

                if ($digits[0] -eq '9') {
                    $text = $text.TrimEnd('0')
                }

                if ($text -ne '') {
                    $text = $rest[0] + $text
                }

                $len = $digits.Length + 1
                break
            }
        }

        if ($null -eq $text) {
            [void]$out.Append($Layout[$i])
            $i++
        } else {
            [void]$out.Append($text)
            $i += $len
        }
    }

    return $out.ToString()
}

function GbtCarTime {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' 'light_blue'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'light_gray'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $now = Get-Date

    return GbtNewCar (GbtModelTime) `
    (GbtSettingBool 'GBT_CAR_TIME_DISPLAY' $true) `
    (GbtSettingBool 'GBT_CAR_TIME_WRAP' $false)
}
