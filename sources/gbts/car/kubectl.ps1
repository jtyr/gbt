# Kubectl car: shows the current Kubernetes context and namespace.

# Returns the information about the current context. It uses kubectl to read
# the config files (KUBECONFIG or ~/.kube/config).
function GbtCarKubectlContext {
    $info = @{ context = ''; cluster = ''; authInfo = ''; namespace = '' }

    if (-not (Get-Command kubectl -CommandType Application -ErrorAction SilentlyContinue)) {
        return $info
    }

    $r = GbtRun 'kubectl' @('config', 'view', '-o', 'json')

    if ($r.Rc -ne 0 -or $r.Out -eq '') {
        return $info
    }

    try {
        $config = $r.Out | ConvertFrom-Json
    } catch {
        return $info
    }

    $info.context = [string]$config.'current-context'

    # The namespace only makes sense within the current context
    if ($info.context -ne '') {
        foreach ($c in $config.contexts) {
            if ($c.name -eq $info.context) {
                $info.cluster = [string]$c.context.cluster
                $info.authInfo = [string]$c.context.user
                $info.namespace = 'default'

                if ($c.context.namespace) {
                    $info.namespace = [string]$c.context.namespace
                }

                break
            }
        }
    }

    return $info
}

function GbtCarKubectl {
    $defaultRootBg = GbtSetting 'GBT_CAR_BG' '26'
    $defaultRootFg = GbtSetting 'GBT_CAR_FG' 'white'
    $defaultRootFm = GbtSetting 'GBT_CAR_FM' 'none'
    $defaultSep = $script:GbtUnset

    $contextInfo = GbtCarKubectlContext

    return GbtNewCar (GbtModelKubectl) `
    (GbtSettingBool 'GBT_CAR_KUBECTL_DISPLAY' ($contextInfo.context -ne '')) `
    (GbtSettingBool 'GBT_CAR_KUBECTL_WRAP' $false)
}
