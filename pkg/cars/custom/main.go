// Package custom implements the car which shows the output of a user-defined command.
package custom

import (
	"fmt"
	"strings"

	"github.com/jtyr/gbt/pkg/core/car"
	"github.com/jtyr/gbt/pkg/core/settings"
	"github.com/jtyr/gbt/pkg/core/utils"
)

// Car inherits the core.Car.
type Car struct {
	car.Car
}

// Init initializes the car.
func (c *Car) Init() {
	defaultRootBg := c.Setting("GBT_CAR_BG", "130")
	defaultRootFg := c.Setting("GBT_CAR_FG", "white")
	defaultRootFm := c.Setting("GBT_CAR_FM", "none")
	defaultSep := "\000"

	prefix := fmt.Sprintf("GBT_CAR_CUSTOM%s", strings.ToUpper(c.Params["name"].(string)))
	defaultTextText := "?"
	defaultTextCmd := c.Setting(fmt.Sprintf("%s_TEXT_CMD", prefix), "")
	defaultDisplayCmd := c.Setting(fmt.Sprintf("%s_DISPLAY_CMD", prefix), "")
	defaultDisplay := true

	if defaultTextCmd != "" {
		shellExecutor := c.Setting(
			fmt.Sprintf("%s_TEXT_EXECUTOR", prefix),
			c.Setting("GBT_CAR_CUSTOM_EXECUTOR", "sh"))
		shellExecutorParam := c.Setting(
			fmt.Sprintf("%s_TEXT_EXECUTOR_PARAM", prefix),
			c.Setting("GBT_CAR_CUSTOM_EXECUTOR_PARAM", "-c"))
		_, defaultTextText, _ = utils.Run([]string{shellExecutor, shellExecutorParam, defaultTextCmd})
	}

	if defaultDisplayCmd != "" {
		shellExecutor := c.Setting(
			fmt.Sprintf("%s_DISPLAY_EXECUTOR", prefix),
			c.Setting("GBT_CAR_CUSTOM_EXECUTOR", "sh"))
		shellExecutorParam := c.Setting(
			fmt.Sprintf("%s_TEXT_DISPLAY_EXECUTOR_PARAM", prefix),
			c.Setting("GBT_CAR_CUSTOM_EXECUTOR_PARAM", "-c"))
		_, defaultDisplayOutput, _ := utils.Run([]string{shellExecutor, shellExecutorParam, defaultDisplayCmd})

		if !settings.IsTrue(defaultDisplayOutput) {
			defaultDisplay = false
		}
	}

	c.Model = map[string]car.ModelElement{
		"root": {
			Bg:   c.Setting(fmt.Sprintf("%s_BG", prefix), defaultRootBg),
			Fg:   c.Setting(fmt.Sprintf("%s_FG", prefix), defaultRootFg),
			Fm:   c.Setting(fmt.Sprintf("%s_FM", prefix), defaultRootFm),
			Text: c.Setting(fmt.Sprintf("%s_FORMAT", prefix), " {{ Text }} "),
		},
		"Text": {
			Bg: c.Setting(
				fmt.Sprintf("%s_TEXT_BG", prefix), c.Setting(
					fmt.Sprintf("%s_BG", prefix), defaultRootBg)),
			Fg: c.Setting(
				fmt.Sprintf("%s_TEXT_FG", prefix), c.Setting(
					fmt.Sprintf("%s_FG", prefix), defaultRootFg)),
			Fm: c.Setting(
				fmt.Sprintf("%s_TEXT_FM", prefix), c.Setting(
					fmt.Sprintf("%s_FM", prefix), defaultRootFm)),
			Text: c.Setting(
				fmt.Sprintf("%s_TEXT_TEXT", prefix), defaultTextText),
		},
		"Sep": {
			Bg: c.Setting(
				fmt.Sprintf("%s_SEP_BG", prefix), c.Setting(
					"GBT_SEPARATOR_BG", defaultSep)),
			Fg: c.Setting(
				fmt.Sprintf("%s_SEP_FG", prefix), c.Setting(
					"GBT_SEPARATOR_FG", defaultSep)),
			Fm: c.Setting(
				fmt.Sprintf("%s_SEP_FM", prefix), c.Setting(
					"GBT_SEPARATOR_FM", defaultSep)),
			Text: c.Setting(
				fmt.Sprintf("%s_SEP", prefix), c.Setting(
					fmt.Sprintf("%s_SEP_TEXT", prefix), c.Setting(
						"GBT_SEPARATOR", defaultSep))),
		},
	}

	c.Display = c.SettingBool(fmt.Sprintf("%s_DISPLAY", prefix), defaultDisplay)
	c.Wrap = c.SettingBool(fmt.Sprintf("%s_WRAP", prefix), false)
}
