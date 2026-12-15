// Package sign implements the car which shows the prompt sign.
package sign

import (
	"os/user"

	"github.com/jtyr/gbt/pkg/core/car"
)

// Car inherits the core.Car.
type Car struct {
	car.Car
}

// Admin UID.
var adminUID = "0"

// Init initializes the car.
func (c *Car) Init() {
	defaultRootBg := c.Setting("GBT_CAR_BG", "default")
	defaultRootFg := c.Setting("GBT_CAR_FG", "default")
	defaultRootFm := c.Setting("GBT_CAR_FM", "none")
	defaultSep := "\000"

	symbolFormat := "{{ User }}"
	curUser, _ := user.Current()

	if curUser.Uid == adminUID {
		symbolFormat = "{{ Admin }}"
	}

	c.Model = map[string]car.ModelElement{
		"root": {
			Bg:   c.Setting("GBT_CAR_SIGN_BG", defaultRootBg),
			Fg:   c.Setting("GBT_CAR_SIGN_FG", defaultRootFg),
			Fm:   c.Setting("GBT_CAR_SIGN_FM", defaultRootFm),
			Text: c.Setting("GBT_CAR_SIGN_FORMAT", " {{ Symbol }} "),
		},
		"Symbol": {
			Bg: c.Setting(
				"GBT_CAR_SIGN_SYMBOL_BG", c.Setting(
					"GBT_CAR_SIGN_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_SIGN_SYMBOL_FG", c.Setting(
					"GBT_CAR_SIGN_FG", "green")),
			Fm: c.Setting(
				"GBT_CAR_SIGN_SYMBOL_FM", c.Setting(
					"GBT_CAR_SIGN_FM", "bold")),
			Text: c.Setting("GBT_CAR_SIGN_SYMBOL_FORMAT", symbolFormat),
		},
		"User": {
			Bg: c.Setting(
				"GBT_CAR_SIGN_USER_BG", c.Setting(
					"GBT_CAR_SIGN_BG", defaultRootBg)),
			Fg: c.Setting("GBT_CAR_SIGN_USER_FG", "light_green"),
			Fm: c.Setting(
				"GBT_CAR_SIGN_USER_FM", c.Setting(
					"GBT_CAR_SIGN_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_SIGN_USER_TEXT", "$"),
		},
		"Admin": {
			Bg: c.Setting(
				"GBT_CAR_SIGN_ADMIN_BG", c.Setting(
					"GBT_CAR_SIGN_BG", defaultRootBg)),
			Fg: c.Setting("GBT_CAR_SIGN_ADMIN_FG", "red"),
			Fm: c.Setting(
				"GBT_CAR_SIGN_ADMIN_FM", c.Setting(
					"GBT_CAR_SIGN_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_SIGN_ADMIN_TEXT", "#"),
		},
		"Sep": {
			Bg: c.Setting(
				"GBT_CAR_SIGN_SEP_BG", c.Setting(
					"GBT_SEPARATOR_BG", defaultSep)),
			Fg: c.Setting(
				"GBT_CAR_SIGN_SEP_FG", c.Setting(
					"GBT_SEPARATOR_FG", defaultSep)),
			Fm: c.Setting(
				"GBT_CAR_SIGN_SEP_FM", c.Setting(
					"GBT_SEPARATOR_FM", defaultSep)),
			Text: c.Setting(
				"GBT_CAR_SIGN_SEP", c.Setting(
					"GBT_CAR_SIGN_SEP_TEXT", c.Setting(
						"GBT_SEPARATOR", defaultSep))),
		},
	}

	c.Display = c.SettingBool("GBT_CAR_SIGN_DISPLAY", true)
	c.Wrap = c.SettingBool("GBT_CAR_SIGN_WRAP", false)
}
