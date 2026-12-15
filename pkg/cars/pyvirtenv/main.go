// Package pyvirtenv implements the car which shows the active Python virtual environment.
package pyvirtenv

import (
	"path"

	"github.com/jtyr/gbt/pkg/core/car"
)

// Car inherits the core.Car.
type Car struct {
	car.Car
}

// Init initializes the car.
func (c *Car) Init() {
	defaultRootBg := c.Setting("GBT_CAR_BG", "222")
	defaultRootFg := c.Setting("GBT_CAR_FG", "black")
	defaultRootFm := c.Setting("GBT_CAR_FM", "none")
	defaultSep := "\000"

	c.Model = map[string]car.ModelElement{
		"root": {
			Bg:   c.Setting("GBT_CAR_PYVIRTENV_BG", defaultRootBg),
			Fg:   c.Setting("GBT_CAR_PYVIRTENV_FG", defaultRootFg),
			Fm:   c.Setting("GBT_CAR_PYVIRTENV_FM", defaultRootFm),
			Text: c.Setting("GBT_CAR_PYVIRTENV_FORMAT", " {{ Icon }} {{ Name }} "),
		},
		"Icon": {
			Bg: c.Setting(
				"GBT_CAR_PYVIRTENV_ICON_BG", c.Setting(
					"GBT_CAR_PYVIRTENV_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_PYVIRTENV_ICON_FG", c.Setting(
					"GBT_CAR_PYVIRTENV_FG", "33")),
			Fm: c.Setting(
				"GBT_CAR_PYVIRTENV_ICON_FM", c.Setting(
					"GBT_CAR_PYVIRTENV_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_PYVIRTENV_ICON_TEXT", "\ue73c"),
		},
		"Name": {
			Bg: c.Setting(
				"GBT_CAR_PYVIRTENV_NAME_BG", c.Setting(
					"GBT_CAR_PYVIRTENV_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_PYVIRTENV_NAME_FG", c.Setting(
					"GBT_CAR_PYVIRTENV_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_PYVIRTENV_NAME_FM", c.Setting(
					"GBT_CAR_PYVIRTENV_FM", defaultRootFm)),
			Text: c.Setting(
				"GBT_CAR_PYVIRTENV_NAME_TEXT",
				path.Base(c.Setting("VIRTUAL_ENV", ""))),
		},
		"Sep": {
			Bg: c.Setting(
				"GBT_CAR_PYVIRTENV_SEP_BG", c.Setting(
					"GBT_SEPARATOR_BG", defaultSep)),
			Fg: c.Setting(
				"GBT_CAR_PYVIRTENV_SEP_FG", c.Setting(
					"GBT_SEPARATOR_FG", defaultSep)),
			Fm: c.Setting(
				"GBT_CAR_PYVIRTENV_SEP_FM", c.Setting(
					"GBT_SEPARATOR_FM", defaultSep)),
			Text: c.Setting(
				"GBT_CAR_PYVIRTENV_SEP", c.Setting(
					"GBT_CAR_PYVIRTENV_SEP_TEXT", c.Setting(
						"GBT_SEPARATOR", defaultSep))),
		},
	}

	if c.Setting("VIRTUAL_ENV", "") != "" {
		c.Display = c.SettingBool("GBT_CAR_PYVIRTENV_DISPLAY", true)
	} else {
		c.Display = c.SettingBool("GBT_CAR_PYVIRTENV_DISPLAY", false)
	}

	c.Wrap = c.SettingBool("GBT_CAR_PYVIRTENV_WRAP", false)
}
