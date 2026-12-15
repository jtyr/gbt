// Package ttime implements the car which shows the current date and time.
package ttime

import (
	"time"

	"github.com/jtyr/gbt/pkg/core/car"
)

// Car inherits the core.Car.
type Car struct {
	car.Car
}

// Reference to the time.Now() function.
var tnow = time.Now

// Init initializes the car.
func (c *Car) Init() {
	defaultRootBg := c.Setting("GBT_CAR_BG", "light_blue")
	defaultRootFg := c.Setting("GBT_CAR_FG", "light_gray")
	defaultRootFm := c.Setting("GBT_CAR_FM", "none")
	defaultSep := "\000"

	c.Model = map[string]car.ModelElement{
		"root": {
			Bg:   c.Setting("GBT_CAR_TIME_BG", defaultRootBg),
			Fg:   c.Setting("GBT_CAR_TIME_FG", defaultRootFg),
			Fm:   c.Setting("GBT_CAR_TIME_FM", defaultRootFm),
			Text: c.Setting("GBT_CAR_TIME_FORMAT", " {{ DateTime }} "),
		},
		"DateTime": {
			Bg: c.Setting(
				"GBT_CAR_TIME_DATETIME_BG", c.Setting(
					"GBT_CAR_TIME_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_TIME_DATETIME_FG", c.Setting(
					"GBT_CAR_TIME_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_TIME_DATETIME_FM", c.Setting(
					"GBT_CAR_TIME_FM", defaultRootFm)),
			Text: c.Setting(
				"GBT_CAR_TIME_DATETIME_FORMAT", "{{ Date }} {{ Time }}"),
		},
		"Date": {
			Bg: c.Setting(
				"GBT_CAR_TIME_DATE_BG", c.Setting(
					"GBT_CAR_TIME_DATETIME_BG", c.Setting(
						"GBT_CAR_TIME_BG", defaultRootBg))),
			Fg: c.Setting(
				"GBT_CAR_TIME_DATE_FG", c.Setting(
					"GBT_CAR_TIME_DATETIME_FG", c.Setting(
						"GBT_CAR_TIME_FG", defaultRootFg))),
			Fm: c.Setting(
				"GBT_CAR_TIME_DATE_FM", c.Setting(
					"GBT_CAR_TIME_DATETIME_FM", c.Setting(
						"GBT_CAR_TIME_FM", defaultRootFm))),
			Text: tnow().Format(
				c.Setting("GBT_CAR_TIME_DATE_FORMAT", "Mon 02 Jan")),
		},
		"Time": {
			Bg: c.Setting(
				"GBT_CAR_TIME_TIME_BG", c.Setting(
					"GBT_CAR_TIME_DATETIME_BG", c.Setting(
						"GBT_CAR_TIME_BG", defaultRootBg))),
			Fg: c.Setting(
				"GBT_CAR_TIME_TIME_FG", c.Setting(
					"GBT_CAR_TIME_DATETIME_FG", c.Setting(
						"GBT_CAR_TIME_FG", "light_yellow"))),
			Fm: c.Setting(
				"GBT_CAR_TIME_TIME_FM", c.Setting(
					"GBT_CAR_TIME_DATETIME_FM", c.Setting(
						"GBT_CAR_TIME_FM", defaultRootFm))),
			Text: tnow().Format(
				c.Setting("GBT_CAR_TIME_TIME_FORMAT", "15:04:05")),
		},
		"Sep": {
			Bg: c.Setting(
				"GBT_CAR_TIME_SEP_BG", c.Setting(
					"GBT_SEPARATOR_BG", defaultSep)),
			Fg: c.Setting(
				"GBT_CAR_TIME_SEP_FG", c.Setting(
					"GBT_SEPARATOR_FG", defaultSep)),
			Fm: c.Setting(
				"GBT_CAR_TIME_SEP_FM", c.Setting(
					"GBT_SEPARATOR_FM", defaultSep)),
			Text: c.Setting(
				"GBT_CAR_TIME_SEP", c.Setting(
					"GBT_CAR_TIME_SEP_TEXT", c.Setting(
						"GBT_SEPARATOR", defaultSep))),
		},
	}

	c.Display = c.SettingBool("GBT_CAR_TIME_DISPLAY", true)
	c.Wrap = c.SettingBool("GBT_CAR_TIME_WRAP", false)
}
