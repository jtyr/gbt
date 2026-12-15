# Hostname car: shows the user and the host name.

# Returns the current user like the Go user.Current().
function GbtCurrentUser {
    if (GbtIsWindows) {
        return @{ Username = "$env:USERDOMAIN\$env:USERNAME" }
    }

    return @{ Username = [Environment]::UserName }
}

# Returns true if the current user is root. Windows administrators aren't
# considered as admins like in the Go implementation.
function GbtIsAdmin {
    if ($null -eq $script:GbtIsAdminCache) {
        $script:GbtIsAdminCache = $false

        if (-not (GbtIsWindows)) {
            $script:GbtIsAdminCache = (GbtRun 'id' @('-u')).Out -eq '0'
        }
    }

    return $script:GbtIsAdminCache
}

function GbtCarHostname {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' 'dark_gray'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' '252'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $curUser = GbtCurrentUser
    $hostname = [Net.Dns]::GetHostName().Split('.')[0]
    $uaFormat = '{{ User }}'

    if (GbtIsAdmin) {
        $uaFormat = '{{ Admin }}'
    }

    return GbtNewCar (GbtModelHostname) `
    (GbtSettingBool 'GBT_CAR_HOSTNAME_DISPLAY' $true) `
    (GbtSettingBool 'GBT_CAR_HOSTNAME_WRAP' $false)
}
