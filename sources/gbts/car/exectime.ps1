# ExecTime car: shows the execution time of the last command.

# Returns the number of seconds since the start of the last command.
function GbtCarExectimeSeconds {
    $now = ([DateTime]::UtcNow.Ticks - 621355968000000000) / 1e7

    return $now - (GbtSettingFloat 'GBT_CAR_EXECTIME_SECS' $now)
}

function GbtCarExectime {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' 'light_gray'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'black'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $inv = [Globalization.CultureInfo]::InvariantCulture
    $precision = GbtSettingInt 'GBT_CAR_EXECTIME_PRECISION' 0
    $execs = GbtCarExectimeSeconds

    $hours = [int][math]::Truncate($execs / 3600)
    $mins = [int][math]::Truncate(($execs - $hours * 3600) / 60)
    $secs = [int][math]::Truncate($execs - $hours * 3600 - $mins * 60)

    # Duration
    $subsecs = $execs - [math]::Truncate($execs)
    $millis = 0
    $micros = 0
    $nanos = 0

    if ($precision -gt 0) {
        $subsecs *= 1e3
        $millis = [int][math]::Truncate($subsecs)

        if ($precision -gt 3 -or ($secs -eq 0 -and $millis -eq 0)) {
            $subsecs = ($subsecs - [math]::Truncate($subsecs)) * 1e3
            $micros = [int][math]::Truncate($subsecs)

            if ($precision -gt 6 -or ($secs -eq 0 -and $millis -eq 0 -and $micros -eq 0)) {
                $subsecs = ($subsecs - [math]::Truncate($subsecs)) * 1e3
                $nanos = [int][math]::Truncate($subsecs)
            }
        }
    }

    $getDuration = ''

    if ($hours -gt 0) {
        $getDuration += "${hours}h"
    }

    if ($mins -gt 0) {
        $getDuration += "${mins}m"
    }

    if ($secs -gt 0 -or $precision -eq 0) {
        $getDuration += "${secs}s"
    }

    if ($millis -gt 0) {
        $getDuration += "${millis}ms"
    }

    if ($micros -gt 0) {
        $getDuration += "${micros}$([char]0xB5)s"
    }

    if ($nanos -gt 0) {
        $getDuration += "${nanos}ns"
    }

    # Seconds
    $getSeconds = $execs.ToString("F$precision", $inv)

    # Time
    $subsecsText = ''

    if ($precision -gt 0) {
        $subsecsText = '.' + ($execs - [math]::Truncate($execs)).ToString("F$precision", $inv).Substring(2)
    }

    $getTime = '{0:D2}:{1:D2}:{2:D2}{3}' -f $hours, $mins, $secs, $subsecsText

    return GbtNewCar (GbtModelExectime) `
    (GbtSettingBool 'GBT_CAR_EXECTIME_DISPLAY' $true) `
    (GbtSettingBool 'GBT_CAR_EXECTIME_WRAP' $false)
}
