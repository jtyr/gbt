# Status car: shows the exit code of the last command.

$script:GbtSignals = @{
    '-1'  = 'FATAL'
    '0'   = 'OK'
    '1'   = 'FAIL'
    '2'   = 'BLTINMUSE'
    '6'   = 'UNKADDR'
    '126' = 'NOEXEC'
    '127' = 'NOTFOUND'
    '129' = 'SIGHUP'
    '130' = 'SIGINT'
    '131' = 'SIGQUIT'
    '132' = 'SIGILL'
    '133' = 'SIGTRAP'
    '134' = 'SIGABRT'
    '135' = 'SIGBUS'
    '136' = 'SIGFPE'
    '137' = 'SIGKILL'
    '138' = 'SIGUSR1'
    '139' = 'SIGSEGV'
    '140' = 'SIGUSR2'
    '141' = 'SIGPIPE'
    '142' = 'SIGALRM'
    '143' = 'SIGTERM'
    '145' = 'SIGCHLD'
    '146' = 'SIGCONT'
    '147' = 'SIGSTOP'
    '148' = 'SIGTSTP'
    '149' = 'SIGTTIN'
    '150' = 'SIGTTOU'
}

function GbtCarStatus([string]$Code) {
    $defaultErrorBg = GbtSetting 'GBT_CAR_BG' 'red'
    $defaultErrorFg = GbtSetting 'GBT_CAR_FG' 'light_gray'
    $defaultErrorFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultOkBg = GbtSetting 'GBT_CAR_BG' 'green'
    $defaultOkFg = GbtSetting 'GBT_CAR_FG' 'light_gray'
    $defaultOkFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultRootBg = $defaultErrorBg
    $defaultRootFg = $defaultErrorFg
    $defaultRootFm = $defaultErrorFm
    $defaultSep = $script:GbtUnset

    $hasCode = $Code -ne ''
    $isOk = -not $hasCode -or $Code -eq '0'

    $defaultDetailsFormat = ' {{ Signal }}'
    $defaultSymbolFormat = '{{ Error }}'
    $defaultCodeText = '?'
    $getSignal = '?'

    if ($hasCode) {
        $defaultCodeText = $Code
        $getSignal = 'UNK'

        if ($script:GbtSignals.ContainsKey($Code)) {
            $getSignal = $script:GbtSignals[$Code]
        }
    }

    if ($isOk) {
        $defaultRootBg = $defaultOkBg
        $defaultRootFg = $defaultOkFg
        $defaultRootFm = $defaultOkFm
        $defaultDetailsFormat = ''
        $defaultSymbolFormat = '{{ Ok }}'
    } else {
        $defaultDetailsFormat = GbtSetting 'GBT_CAR_STATUS_DETAILS_FORMAT' $defaultDetailsFormat
    }

    return GbtNewCar (GbtModelStatus) `
    (GbtSettingBool 'GBT_CAR_STATUS_DISPLAY' (-not $isOk)) `
    (GbtSettingBool 'GBT_CAR_STATUS_WRAP' $false)
}
