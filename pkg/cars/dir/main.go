// Package dir implements the car which shows the current directory.
package dir

import (
	"os"
	"strings"

	"github.com/jtyr/gbt/pkg/core/car"
)

// Car inherits the core.Car.
type Car struct {
	car.Car
}

// Max length of a dir name
const maxDirNameLen = 255

// To be able to mock the OS path separator
var osSep = string(os.PathSeparator)

// getDir returns the directory name.
func (c *Car) getDir() (ret string) {
	wd, _ := os.Getwd()
	sep := osSep

	pwd := c.Setting("PWD", wd)
	dirSep := c.Setting("GBT_CAR_DIR_DIRSEP", sep)
	userDirSign := c.Setting("GBT_CAR_DIR_HOMESIGN", "~")
	depth := c.SettingInt("GBT_CAR_DIR_DEPTH", 1)
	nonCurLen := c.SettingInt("GBT_CAR_DIR_NONCURLEN", maxDirNameLen)

	if userDirSign != "" {
		pwd = strings.Replace(pwd, c.HomeDir(), userDirSign, 1)
	}

	dirs := strings.Split(pwd, sep)
	dirsLen := len(dirs)

	if depth > dirsLen {
		depth = dirsLen
	}

	if depth > 1 && nonCurLen < maxDirNameLen {
		for i := 1; i < dirsLen-1; i++ {
			// Truncate by characters, not by bytes
			if r := []rune(dirs[i]); len(r) > nonCurLen {
				dirs[i] = string(r[:nonCurLen])
			}
		}
	} else if depth == 1 && dirsLen == 2 && len(dirs[1]) == 0 {
		ret += dirs[0]
	}

	switch pwd {
	case sep:
		ret += dirSep
	case sep + sep:
		ret += dirSep + dirSep
	case "~":
		ret += pwd
	default:
		ret += strings.Join(dirs[(dirsLen-depth):], dirSep)
	}

	return
}

// Init initializes the car.
func (c *Car) Init() {
	defaultRootBg := c.Setting("GBT_CAR_BG", "blue")
	defaultRootFg := c.Setting("GBT_CAR_FG", "light_gray")
	defaultRootFm := c.Setting("GBT_CAR_FM", "none")
	defaultSep := "\000"

	c.Model = map[string]car.ModelElement{
		"root": {
			Bg:   c.Setting("GBT_CAR_DIR_BG", defaultRootBg),
			Fg:   c.Setting("GBT_CAR_DIR_FG", defaultRootFg),
			Fm:   c.Setting("GBT_CAR_DIR_FM", defaultRootFm),
			Text: c.Setting("GBT_CAR_DIR_FORMAT", " {{ Dir }} "),
		},
		"Dir": {
			Bg: c.Setting(
				"GBT_CAR_DIR_DIR_BG", c.Setting(
					"GBT_CAR_DIR_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_DIR_DIR_FG", c.Setting(
					"GBT_CAR_DIR_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_DIR_DIR_FM", c.Setting(
					"GBT_CAR_DIR_FM", defaultRootFm)),
			Text: c.Setting("GBT_CAR_DIR_DIR_TEXT", c.getDir()),
		},
		"Sep": {
			Bg: c.Setting(
				"GBT_CAR_DIR_SEP_BG", c.Setting(
					"GBT_SEPARATOR_BG", defaultSep)),
			Fg: c.Setting(
				"GBT_CAR_DIR_SEP_FG", c.Setting(
					"GBT_SEPARATOR_FG", defaultSep)),
			Fm: c.Setting(
				"GBT_CAR_DIR_SEP_FM", c.Setting(
					"GBT_SEPARATOR_FM", defaultSep)),
			Text: c.Setting(
				"GBT_CAR_DIR_SEP", c.Setting(
					"GBT_CAR_DIR_SEP_TEXT", c.Setting(
						"GBT_SEPARATOR", defaultSep))),
		},
	}

	c.Display = c.SettingBool("GBT_CAR_DIR_DISPLAY", true)
	c.Wrap = c.SettingBool("GBT_CAR_DIR_WRAP", false)
}
