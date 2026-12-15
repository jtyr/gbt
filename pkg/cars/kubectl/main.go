// Package kubectl implements the car which shows the current Kubernetes context and namespace.
package kubectl

import (
	"path/filepath"

	"github.com/jtyr/gbt/pkg/core/car"

	"k8s.io/client-go/tools/clientcmd"
)

// Car inherits the core.Car.
type Car struct {
	car.Car
}

type kubeContextInfo struct {
	context   string
	cluster   string
	authInfo  string
	namespace string
}

// Return the current context information for kubectl.
func (c *Car) getCurrentContext() *kubeContextInfo {
	info := &kubeContextInfo{}

	// Like kubectl, use the files from KUBECONFIG if set, otherwise the
	// default config file in the home directory.
	loadingRules := clientcmd.ClientConfigLoadingRules{
		Precedence: []string{clientcmd.RecommendedHomeFile},
	}

	if kubeconfig := c.Setting(clientcmd.RecommendedConfigPathEnvVar, ""); kubeconfig != "" {
		loadingRules.Precedence = filepath.SplitList(kubeconfig)
	}

	mergedConfig, err := loadingRules.Load()
	if err != nil {
		return info
	}

	info.context = mergedConfig.CurrentContext

	// The namespace only makes sense within the current context.
	if c, ok := mergedConfig.Contexts[info.context]; ok && info.context != "" {
		info.cluster = c.Cluster
		info.authInfo = c.AuthInfo
		info.namespace = "default"

		if len(c.Namespace) > 0 {
			info.namespace = c.Namespace
		}
	}

	return info
}

// Init initializes the car.
func (c *Car) Init() {
	defaultRootBg := c.Setting("GBT_CAR_BG", "26")
	defaultRootFg := c.Setting("GBT_CAR_FG", "white")
	defaultRootFm := c.Setting("GBT_CAR_FM", "none")
	defaultSep := "\000"

	contextInfo := c.getCurrentContext()

	c.Model = map[string]car.ModelElement{
		"root": {
			Bg:   c.Setting("GBT_CAR_KUBECTL_BG", defaultRootBg),
			Fg:   c.Setting("GBT_CAR_KUBECTL_FG", defaultRootFg),
			Fm:   c.Setting("GBT_CAR_KUBECTL_FM", defaultRootFm),
			Text: c.Setting("GBT_CAR_KUBECTL_FORMAT", " {{ Icon }} {{ Context }} ({{ Namespace }}) "),
		},
		"Icon": {
			Bg: c.Setting(
				"GBT_CAR_KUBECTL_ICON_BG", c.Setting(
					"GBT_CAR_KUBECTL_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_KUBECTL_ICON_FG", c.Setting(
					"GBT_CAR_KUBECTL_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_KUBECTL_ICON_FM", c.Setting(
					"GBT_CAR_KUBECTL_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_KUBECTL_ICON_TEXT", "\u2388"),
		},
		"Context": {
			Bg: c.Setting(
				"GBT_CAR_KUBECTL_CONTEXT_BG", c.Setting(
					"GBT_CAR_KUBECTL_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_KUBECTL_CONTEXT_FG", c.Setting(
					"GBT_CAR_KUBECTL_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_KUBECTL_CONTEXT_FM", c.Setting(
					"GBT_CAR_KUBECTL_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_KUBECTL_CONTEXT_TEXT", contextInfo.context),
		},
		"Cluster": {
			Bg: c.Setting(
				"GBT_CAR_KUBECTL_CLUSTER_BG", c.Setting(
					"GBT_CAR_KUBECTL_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_KUBECTL_CLUSTER_FG", c.Setting(
					"GBT_CAR_KUBECTL_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_KUBECTL_CLUSTER_FM", c.Setting(
					"GBT_CAR_KUBECTL_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_KUBECTL_CLUSTER_TEXT", contextInfo.cluster),
		},
		"AuthInfo": {
			Bg: c.Setting(
				"GBT_CAR_KUBECTL_AUTHINFO_BG", c.Setting(
					"GBT_CAR_KUBECTL_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_KUBECTL_AUTHINFO_FG", c.Setting(
					"GBT_CAR_KUBECTL_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_KUBECTL_AUTHINFO_FM", c.Setting(
					"GBT_CAR_KUBECTL_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_KUBECTL_AUTHINFO_TEXT", contextInfo.authInfo),
		},
		"Namespace": {
			Bg: c.Setting(
				"GBT_CAR_KUBECTL_NAMESPACE_BG", c.Setting(
					"GBT_CAR_KUBECTL_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_KUBECTL_NAMESPACE_FG", c.Setting(
					"GBT_CAR_KUBECTL_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_KUBECTL_NAMESPACE_FM", c.Setting(
					"GBT_CAR_KUBECTL_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_KUBECTL_NAMESPACE_TEXT", contextInfo.namespace),
		},
		"Sep": {
			Bg: c.Setting(
				"GBT_CAR_KUBECTL_SEP_BG", c.Setting(
					"GBT_SEPARATOR_BG", defaultSep)),
			Fg: c.Setting(
				"GBT_CAR_KUBECTL_SEP_FG", c.Setting(
					"GBT_SEPARATOR_FG", defaultSep)),
			Fm: c.Setting(
				"GBT_CAR_KUBECTL_SEP_FM", c.Setting(
					"GBT_SEPARATOR_FM", defaultSep)),
			Text: c.Setting(
				"GBT_CAR_KUBECTL_SEP", c.Setting(
					"GBT_CAR_KUBECTL_SEP_TEXT", c.Setting(
						"GBT_SEPARATOR", defaultSep))),
		},
	}

	c.Display = c.SettingBool("GBT_CAR_KUBECTL_DISPLAY", len(contextInfo.context) > 0)
	c.Wrap = c.SettingBool("GBT_CAR_KUBECTL_WRAP", false)
}
