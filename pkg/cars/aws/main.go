// Package aws implements the car which shows the AWS profile and region.
package aws

import (
	"fmt"
	"os/user"
	"path/filepath"

	"github.com/jtyr/gbt/pkg/core/car"

	"gopkg.in/go-ini/ini.v1"
)

// Car inherits the core.Car.
type Car struct {
	car.Car
}

// To be able to fake the user's home directory
var usr, _ = user.Current()

// Init initializes the car.
func (c *Car) Init() {
	defaultRootBg := c.Setting("GBT_CAR_BG", "166")
	defaultRootFg := c.Setting("GBT_CAR_FG", "white")
	defaultRootFm := c.Setting("GBT_CAR_FM", "none")
	defaultSep := "\000"

	profile := c.Setting("AWS_PROFILE", "default")
	region := c.Setting("AWS_DEFAULT_REGION", "")

	c.Display = c.SettingBool("GBT_CAR_AWS_DISPLAY", true)

	if c.Display {
		configFile := filepath.Join(usr.HomeDir, ".aws", "config")
		cfg, err := ini.Load(configFile)

		if err == nil {
			if region == "" {
				profileSection := profile

				if profile != "default" {
					profileSection = fmt.Sprintf("profile %s", profile)
				}

				region = cfg.Section(profileSection).Key("region").String()
			}
		}
	}

	c.Model = map[string]car.ModelElement{
		"root": {
			Bg:   c.Setting("GBT_CAR_AWS_BG", defaultRootBg),
			Fg:   c.Setting("GBT_CAR_AWS_FG", defaultRootFg),
			Fm:   c.Setting("GBT_CAR_AWS_FM", defaultRootFm),
			Text: c.Setting("GBT_CAR_AWS_FORMAT", " {{ Icon }} {{ Profile }} "),
		},
		"Icon": {
			Bg: c.Setting(
				"GBT_CAR_AWS_ICON_BG", c.Setting(
					"GBT_CAR_AWS_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_AWS_ICON_FG", c.Setting(
					"GBT_CAR_AWS_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_AWS_ICON_FM", c.Setting(
					"GBT_CAR_AWS_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_AWS_ICON_TEXT", "\uf52d"),
		},
		"Profile": {
			Bg: c.Setting(
				"GBT_CAR_AWS_CONFIG_BG", c.Setting(
					"GBT_CAR_AWS_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_AWS_CONFIG_FG", c.Setting(
					"GBT_CAR_AWS_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_AWS_CONFIG_FM", c.Setting(
					"GBT_CAR_AWS_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_AWS_CONFIG_TEXT", profile),
		},
		"Region": {
			Bg: c.Setting(
				"GBT_CAR_AWS_ACCOUNT_BG", c.Setting(
					"GBT_CAR_AWS_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_AWS_ACCOUNT_FG", c.Setting(
					"GBT_CAR_AWS_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_AWS_ACCOUNT_FM", c.Setting(
					"GBT_CAR_AWS_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_AWS_ACCOUNT_TEXT", region),
		},
		"Sep": {
			Bg: c.Setting(
				"GBT_CAR_AWS_SEP_BG", c.Setting(
					"GBT_SEPARATOR_BG", defaultSep)),
			Fg: c.Setting(
				"GBT_CAR_AWS_SEP_FG", c.Setting(
					"GBT_SEPARATOR_FG", defaultSep)),
			Fm: c.Setting(
				"GBT_CAR_AWS_SEP_FM", c.Setting(
					"GBT_SEPARATOR_FM", defaultSep)),
			Text: c.Setting(
				"GBT_CAR_AWS_SEP", c.Setting(
					"GBT_CAR_AWS_SEP_TEXT", c.Setting(
						"GBT_SEPARATOR", defaultSep))),
		},
	}

	c.Wrap = c.SettingBool("GBT_CAR_AWS_WRAP", false)
}
