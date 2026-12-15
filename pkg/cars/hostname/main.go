// Package hostname implements the car which shows the user and host name.
package hostname

import (
	"fmt"
	"os"
	"os/user"
	"strings"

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
	defaultRootBg := c.Setting("GBT_CAR_BG", "dark_gray")
	defaultRootFg := c.Setting("GBT_CAR_FG", "252")
	defaultRootFm := c.Setting("GBT_CAR_FM", "none")
	defaultSep := "\000"

	curUser, _ := user.Current()
	hostname, _ := os.Hostname()
	hostname = strings.Split(hostname, ".")[0]

	uaFormat := "{{ User }}"

	if curUser.Uid == adminUID {
		uaFormat = "{{ Admin }}"
	}

	c.Model = map[string]car.ModelElement{
		"root": {
			Bg:   c.Setting("GBT_CAR_HOSTNAME_BG", defaultRootBg),
			Fg:   c.Setting("GBT_CAR_HOSTNAME_FG", defaultRootFg),
			Fm:   c.Setting("GBT_CAR_HOSTNAME_FM", defaultRootFm),
			Text: c.Setting("GBT_CAR_HOSTNAME_FORMAT", " {{ UserHost }} "),
		},
		"UserHost": {
			Bg: c.Setting(
				"GBT_CAR_HOSTNAME_USERHOST_BG", c.Setting(
					"GBT_CAR_HOSTNAME_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_HOSTNAME_USERHOST_FG", c.Setting(
					"GBT_CAR_HOSTNAME_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_HOSTNAME_USERHOST_FM", c.Setting(
					"GBT_CAR_HOSTNAME_FM", defaultRootFm)),
			Text: c.Setting(
				"GBT_CAR_HOSTNAME_USERHOST_FORMAT", fmt.Sprintf("%s@{{ Host }}", uaFormat)),
		},
		"Admin": {
			Bg: c.Setting(
				"GBT_CAR_HOSTNAME_ADMIN_BG", c.Setting(
					"GBT_CAR_HOSTNAME_USER_BG", c.Setting(
						"GBT_CAR_HOSTNAME_BG", defaultRootBg))),
			Fg: c.Setting(
				"GBT_CAR_HOSTNAME_ADMIN_FG", c.Setting(
					"GBT_CAR_HOSTNAME_USER_FG", c.Setting(
						"GBT_CAR_HOSTNAME_FG", defaultRootFg))),
			Fm: c.Setting(
				"GBT_CAR_HOSTNAME_ADMIN_FM", c.Setting(
					"GBT_CAR_HOSTNAME_USER_FM", c.Setting(
						"GBT_CAR_HOSTNAME_FM", defaultRootFm))),
			Text: c.Setting("GBT_CAR_HOSTNAME_ADMIN_TEXT", curUser.Username),
		},
		"User": {
			Bg: c.Setting(
				"GBT_CAR_HOSTNAME_USER_BG", c.Setting(
					"GBT_CAR_HOSTNAME_USER_BG", c.Setting(
						"GBT_CAR_HOSTNAME_BG", defaultRootBg))),
			Fg: c.Setting(
				"GBT_CAR_HOSTNAME_USER_FG", c.Setting(
					"GBT_CAR_HOSTNAME_USER_FG", c.Setting(
						"GBT_CAR_HOSTNAME_FG", defaultRootFg))),
			Fm: c.Setting(
				"GBT_CAR_HOSTNAME_USER_FM", c.Setting(
					"GBT_CAR_HOSTNAME_USER_FM", c.Setting(
						"GBT_CAR_HOSTNAME_FM", defaultRootFm))),
			Text: c.Setting("GBT_CAR_HOSTNAME_USER_TEXT", curUser.Username),
		},
		"Host": {
			Bg: c.Setting(
				"GBT_CAR_HOSTNAME_HOST_BG", c.Setting(
					"GBT_CAR_HOSTNAME_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_HOSTNAME_HOST_FG", c.Setting(
					"GBT_CAR_HOSTNAME_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_HOSTNAME_HOST_FM", c.Setting(
					"GBT_CAR_HOSTNAME_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_HOSTNAME_HOST_TEXT", hostname),
		},
		"Sep": {
			Bg: c.Setting(
				"GBT_CAR_HOSTNAME_SEP_BG", c.Setting(
					"GBT_SEPARATOR_BG", defaultSep)),
			Fg: c.Setting(
				"GBT_CAR_HOSTNAME_SEP_FG", c.Setting(
					"GBT_SEPARATOR_FG", defaultSep)),
			Fm: c.Setting(
				"GBT_CAR_HOSTNAME_SEP_FM", c.Setting(
					"GBT_SEPARATOR_FM", defaultSep)),
			Text: c.Setting(
				"GBT_CAR_HOSTNAME_SEP", c.Setting(
					"GBT_CAR_HOSTNAME_SEP_TEXT", c.Setting(
						"GBT_SEPARATOR", defaultSep))),
		},
	}

	c.Display = c.SettingBool("GBT_CAR_HOSTNAME_DISPLAY", true)
	c.Wrap = c.SettingBool("GBT_CAR_HOSTNAME_WRAP", false)
}
