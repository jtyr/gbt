// Package car provides the base Car type and the color and format handling shared by all cars.
package car

import (
	"fmt"
	"os/user"
	"path"
	"regexp"
	"strings"

	"github.com/jtyr/gbt/pkg/core/settings"
)

// ModelElement is an element of which the car model is constructed from.
type ModelElement struct {
	Bg   string
	Fg   string
	Fm   string
	Text string
}

// Car is a type defining the model of the car.
type Car struct {
	Model   map[string]ModelElement
	Display bool
	Sep     string
	Wrap    bool
	Params  map[string]interface{}

	// Settings from which the car reads its configuration. If nil, the
	// settings are read from the environment.
	Settings *settings.Settings
}

// SetSettings sets the settings from which the car reads its configuration.
func (c *Car) SetSettings(s *settings.Settings) {
	c.Settings = s
}

// Setting returns the value of the setting or the fallback if it's not set.
func (c *Car) Setting(key, fallback string) string {
	return c.Settings.Get(key, fallback)
}

// SettingBool is the same like Setting but for boolean values.
func (c *Car) SettingBool(key string, fallback bool) bool {
	return c.Settings.GetBool(key, fallback)
}

// SettingInt is the same like Setting but for integer values.
func (c *Car) SettingInt(key string, fallback int) int {
	return c.Settings.GetInt(key, fallback)
}

// SettingFloat is the same like Setting but for float values.
func (c *Car) SettingFloat(key string, fallback float64) float64 {
	return c.Settings.GetFloat(key, fallback)
}

// HomeDir returns the home directory of the user. Like the shells and the
// cloud CLIs, it prefers the HOME env var (USERPROFILE on Windows).
func (c *Car) HomeDir() string {
	for _, key := range []string{"HOME", "USERPROFILE"} {
		if home := c.Setting(key, ""); home != "" {
			return home
		}
	}

	if u, err := user.Current(); err == nil {
		return u.HomeDir
	}

	return ""
}

// shell returns the shell type for which the escape sequences are generated.
func (c *Car) shell() string {
	return c.Setting("GBT_SHELL", path.Base(c.Setting("SHELL", "bash")))
}

// List of named Standard and High-intensity colors and their ANSI codes.
var colors = map[string]string{
	"black":         "0",
	"red":           "1",
	"green":         "2",
	"yellow":        "3",
	"blue":          "4",
	"magenta":       "5",
	"cyan":          "6",
	"light_gray":    "7",
	"dark_gray":     "8",
	"light_red":     "9",
	"light_green":   "10",
	"light_yellow":  "11",
	"light_blue":    "12",
	"light_magenta": "13",
	"light_cyan":    "14",
	"white":         "15",
}

// List of named Standard and High-intensity colors represented as 216 and Grayscale colors.
var higherColors = map[string]string{
	"black":         "16",
	"red":           "124",
	"green":         "34",
	"yellow":        "100",
	"blue":          "19",
	"magenta":       "90",
	"cyan":          "30",
	"light_gray":    "248",
	"dark_gray":     "240",
	"light_red":     "196",
	"light_green":   "46",
	"light_yellow":  "226",
	"light_blue":    "63",
	"light_magenta": "201",
	"light_cyan":    "51",
	"white":         "231",
}

// SetParamStr sets string value to a parameter.
func (c *Car) SetParamStr(name, value string) {
	if c.Params == nil {
		c.Params = make(map[string]interface{})
	}

	c.Params[name] = value
}

// GetModel returns the Model value.
func (c *Car) GetModel() map[string]ModelElement {
	return c.Model
}

// GetDisplay returns the Display value.
func (c *Car) GetDisplay() bool {
	return c.Display
}

// GetWrap returns the Wrap value.
func (c *Car) GetWrap() bool {
	return c.Wrap
}

var reTemplating = regexp.MustCompile(`{{\s*(\w+)\s*}}`)

// Format initiates replacement of all templating elements.
func (c *Car) Format() string {
	if !c.Display {
		return ""
	}

	text := fmt.Sprintf("%s%s", c.DecorateElement("root", "", "", "", ""), c.Model["root"].Text)

	for range make([]int, 10) {
		match := reTemplating.MatchString(text)

		if match {
			text = reTemplating.ReplaceAllStringFunc(text, c.replaceElement)
		} else {
			break
		}
	}

	return text + c.rootFormatEnd()
}

// rootFormatEnd returns the sequence which ends the root formatting.
func (c *Car) rootFormatEnd() string {
	fm := c.Model["root"].Fm

	if c.GetFormat(fm, false) == "" {
		return ""
	}

	return c.GetFormat(fm, true)
}

// Replaces the specific templating element.
func (c *Car) replaceElement(format string) string {
	match := reTemplating.FindStringSubmatch(format)[1]

	if _, ok := c.Model[match]; !ok {
		return format
	}

	// End the root formatting so it doesn't apply to the element and start
	// it again after the element.
	return fmt.Sprintf(
		"%s%s%s",
		c.rootFormatEnd(),
		c.DecorateElement(match, "", "", "", ""),
		c.DecorateElement("root", "", "", "", ""))
}

// DecorateElement decorates the element text with its colors and formatting.
// The formatting of the root element isn't ended as it applies to the text
// which follows it.
func (c *Car) DecorateElement(element, bg, fg, fm, text string) string {
	fmEnd := ""

	if element != "" {
		e := c.Model[element]

		if element != "root" {
			text = e.Text
		} else {
			text = ""
		}

		bg = c.GetColor(e.Bg, false)
		fg = c.GetColor(e.Fg, true)
		fm = c.GetFormat(e.Fm, false)

		if fm != c.GetFormat("empty", false) {
			if element != "root" {
				fmEnd = c.GetFormat(e.Fm, true)
			}
		} else {
			fm = ""
		}
	}

	return fmt.Sprintf("%s%s%s%s%s", bg, fg, fm, text, fmEnd)
}

// Patterns to parse the color codes.
var reColorNumber = regexp.MustCompile(`^\d{1,3}$`)
var reRgbTriplet = regexp.MustCompile(`^\d{1,3};\d{1,3};\d{1,3}$`)

// GetColor returns color sequence based on the color name or code.
func (c *Car) GetColor(name string, isFg bool) (ret string) {
	kind := "4"
	seq := ""
	esc := "\x1b"

	if isFg {
		kind = "3"
	}

	shell := c.shell()
	forceHigherColors := c.SettingBool("GBT_FORCE_HIGHER_COLORS", true)

	if shell == "_bash" {
		esc = "\\e"
	}

	switch name {
	case "RESETALL":
		seq = fmt.Sprintf("%s[0m", esc)
	case "default":
		// Default
		seq = fmt.Sprintf("%s[%s9m", esc, kind)
	default:
		if val, ok := colors[name]; ok {
			if forceHigherColors {
				val = higherColors[name]
			}

			// Named color
			seq = fmt.Sprintf("%s[%s8;5;%sm", esc, kind, val)
		} else if match := reColorNumber.MatchString(name); match {
			val := name

			if forceHigherColors {
				for k, v := range colors {
					if v == name {
						val = higherColors[k]
					}
				}
			}

			// Color number
			seq = fmt.Sprintf("%s[%s8;5;%sm", esc, kind, val)
		} else if match := reRgbTriplet.MatchString(name); match {
			// RGB color
			seq = fmt.Sprintf("%s[%s8;2;%sm", esc, kind, name)
		} else {
			// If anything else, use default
			seq = fmt.Sprintf("%s[%s9m", esc, kind)
		}
	}

	ret = decorateShell(seq, shell)

	return
}

// GetFormat returns formatting sequence based on the format name.
func (c *Car) GetFormat(name string, end bool) (ret string) {
	seq := ""
	kind := ""
	esc := "\x1b"

	if end {
		kind = "2"
	}

	shell := c.shell()

	if shell == "_bash" {
		esc = "\\e"
	}

	if strings.Contains(name, "normal") {
		seq += fmt.Sprintf("%s[0m", esc)
	}

	if strings.Contains(name, "bold") {
		if end {
			seq += fmt.Sprintf("%s[22m", esc)
		} else {
			seq += fmt.Sprintf("%s[%s1m", esc, kind)
		}
	}

	if strings.Contains(name, "dim") {
		seq += fmt.Sprintf("%s[%s2m", esc, kind)
	}

	if strings.Contains(name, "underline") {
		seq += fmt.Sprintf("%s[%s4m", esc, kind)
	}

	if strings.Contains(name, "blink") {
		seq += fmt.Sprintf("%s[%s5m", esc, kind)
	}

	if strings.Contains(name, "invert") {
		seq += fmt.Sprintf("%s[%s7m", esc, kind)
	}

	if strings.Contains(name, "hide") {
		seq += fmt.Sprintf("%s[%s8m", esc, kind)
	}

	if strings.Contains(name, "strikeout") {
		seq += fmt.Sprintf("%s[%s9m", esc, kind)
	}

	ret = decorateShell(seq, shell)

	return
}

// decorateShell decorates the string with shell-specific closure.
func decorateShell(seq, shell string) (ret string) {
	if len(seq) == 0 {
		return ""
	}

	switch shell {
	case "zsh":
		ret = fmt.Sprintf("%%{%s%%}", seq)
	case "_bash":
		ret = fmt.Sprintf("\\[%s\\]", seq)
	case "plain", "pwsh", "powershell":
		ret = seq
	default:
		// bash
		ret = fmt.Sprintf("\001%s\002", seq)
	}

	return
}
