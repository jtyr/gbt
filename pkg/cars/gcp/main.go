// Package gcp implements the car which shows the GCP account, project and config.
package gcp

import (
	"encoding/json"
	"fmt"
	"os"
	"os/user"
	"runtime"
	"strings"

	"github.com/jtyr/gbt/pkg/core/car"

	"gopkg.in/go-ini/ini.v1"
)

// Car inherits the core.Car.
type Car struct {
	car.Car
}

// OS-specific path separator
const osSep = string(os.PathSeparator)

// To be able to test Windows results.
var runtimeOs = runtime.GOOS

// To be able to fake the user's home directory
var usr, _ = user.Current()

// getDefaultConfDir returns location of the configuration directory used by gcloud.
func (c *Car) getDefaultConfDir() (defaultDir string) {
	baseDir := ""

	if runtimeOs == "windows" {
		baseDir = c.Setting("APPDATA", c.Setting("SystemDrive", "C:"))
	} else {
		userHome := usr.HomeDir
		baseDir = strings.Join([]string{userHome, ".config"}, osSep)
	}

	defaultDir = strings.Join([]string{baseDir, "gcloud"}, osSep)

	return
}

// getActiveConfig returns active config.
func getActiveConfig(configDir string) (config string) {
	dat, err := os.ReadFile(strings.Join([]string{configDir, "active_config"}, osSep))

	if err == nil {
		config = strings.TrimSpace(string(dat))
	}

	return
}

// Init initializes the car.
func (c *Car) Init() {
	defaultRootBg := c.Setting("GBT_CAR_BG", "33")
	defaultRootFg := c.Setting("GBT_CAR_FG", "white")
	defaultRootFm := c.Setting("GBT_CAR_FM", "none")
	defaultSep := "\000"

	config := ""
	account := c.Setting("CLOUDSDK_CORE_ACCOUNT", "")
	project := c.Setting("CLOUDSDK_CORE_PROJECT", "")

	c.Display = c.SettingBool("GBT_CAR_GCP_DISPLAY", true)

	if c.Display {
		if c.Setting("CLOUDSDK_AUTH_CREDENTIAL_FILE_OVERRIDE", "") != "" {
			jsonFile := c.Setting("CLOUDSDK_AUTH_CREDENTIAL_FILE_OVERRIDE", "")
			byteValue, err := os.ReadFile(jsonFile)

			if err == nil {
				var data map[string]interface{}

				if err := json.Unmarshal(byteValue, &data); err == nil {
					if val, ok := data["client_email"].(string); ok {
						account = val
					}
				}
			}
		}

		configDir := c.Setting("CLOUDSDK_CONFIG", c.getDefaultConfDir())
		config = getActiveConfig(configDir)

		configFile := strings.Join([]string{configDir, "configurations", fmt.Sprintf("config_%s", config)}, osSep)
		cfg, err := ini.Load(configFile)

		if err == nil {
			if account == "" {
				account = cfg.Section("core").Key("account").String()
			}

			if project == "" {
				project = cfg.Section("core").Key("project").String()
			}
		}

		if c.Setting("GBT_CAR_GCP_PROJECT_ALIASES", "") != "" {
			for _, pair := range strings.Split(c.Setting("GBT_CAR_GCP_PROJECT_ALIASES", ""), ",") {
				kv := strings.Split(pair, "=")

				if len(kv) == 2 && project == strings.TrimSpace(kv[0]) {
					project = strings.TrimSpace(kv[1])

					break
				}
			}
		}
	}

	c.Model = map[string]car.ModelElement{
		"root": {
			Bg:   c.Setting("GBT_CAR_GCP_BG", defaultRootBg),
			Fg:   c.Setting("GBT_CAR_GCP_FG", defaultRootFg),
			Fm:   c.Setting("GBT_CAR_GCP_FM", defaultRootFm),
			Text: c.Setting("GBT_CAR_GCP_FORMAT", " {{ Icon }} {{ Project }} "),
		},
		"Icon": {
			Bg: c.Setting(
				"GBT_CAR_GCP_ICON_BG", c.Setting(
					"GBT_CAR_GCP_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_GCP_ICON_FG", c.Setting(
					"GBT_CAR_GCP_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_GCP_ICON_FM", c.Setting(
					"GBT_CAR_GCP_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_GCP_ICON_TEXT", "\ue7b2"),
		},
		"Config": {
			Bg: c.Setting(
				"GBT_CAR_GCP_CONFIG_BG", c.Setting(
					"GBT_CAR_GCP_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_GCP_CONFIG_FG", c.Setting(
					"GBT_CAR_GCP_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_GCP_CONFIG_FM", c.Setting(
					"GBT_CAR_GCP_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_GCP_CONFIG_TEXT", config),
		},
		"Account": {
			Bg: c.Setting(
				"GBT_CAR_GCP_ACCOUNT_BG", c.Setting(
					"GBT_CAR_GCP_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_GCP_ACCOUNT_FG", c.Setting(
					"GBT_CAR_GCP_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_GCP_ACCOUNT_FM", c.Setting(
					"GBT_CAR_GCP_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_GCP_ACCOUNT_TEXT", account),
		},
		"Project": {
			Bg: c.Setting(
				"GBT_CAR_GCP_PROJECT_BG", c.Setting(
					"GBT_CAR_GCP_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_GCP_PROJECT_FG", c.Setting(
					"GBT_CAR_GCP_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_GCP_PROJECT_FM", c.Setting(
					"GBT_CAR_GCP_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_GCP_PROJECT_TEXT", project),
		},
		"Sep": {
			Bg: c.Setting(
				"GBT_CAR_GCP_SEP_BG", c.Setting(
					"GBT_SEPARATOR_BG", defaultSep)),
			Fg: c.Setting(
				"GBT_CAR_GCP_SEP_FG", c.Setting(
					"GBT_SEPARATOR_FG", defaultSep)),
			Fm: c.Setting(
				"GBT_CAR_GCP_SEP_FM", c.Setting(
					"GBT_SEPARATOR_FM", defaultSep)),
			Text: c.Setting(
				"GBT_CAR_GCP_SEP", c.Setting(
					"GBT_CAR_GCP_SEP_TEXT", c.Setting(
						"GBT_SEPARATOR", defaultSep))),
		},
	}

	c.Wrap = c.SettingBool("GBT_CAR_GCP_WRAP", false)
}
