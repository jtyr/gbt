// Package status implements the car which shows the exit status of the last command.
package status

import (
	"github.com/jtyr/gbt/pkg/core/car"
)

// Car inherits the core.Car.
type Car struct {
	car.Car
}

func (c *Car) getSignal() (signal string) {
	_, argsExist := c.Params["args"]

	if !argsExist {
		return "?"
	}

	// The bellow statuses are based on the following URLs:
	// https://github.com/bric3/nice-exit-code/blob/master/nice-exit-code.plugin.zsh
	// http://tldp.org/LDP/abs/html/exitcodes.html
	// https://unix.stackexchange.com/a/254747/53489
	switch c.Params["args"] {
	// Usual exit codes
	case "-1":
		return "FATAL"
	case "0":
		return "OK"
	case "1":
		return "FAIL"
	case "2":
		return "BLTINMUSE"
	case "6":
		return "UNKADDR"

	// Issue with the actual command being invoked
	case "126":
		return "NOEXEC"
	case "127":
		return "NOTFOUND"

	// Signal errors (128 + signal)
	case "129":
		return "SIGHUP"
	case "130":
		return "SIGINT"
	case "131":
		return "SIGQUIT"
	case "132":
		return "SIGILL"
	case "133":
		return "SIGTRAP"
	case "134":
		return "SIGABRT"
	case "135":
		return "SIGBUS"
	case "136":
		return "SIGFPE"
	case "137":
		return "SIGKILL"
	case "138":
		return "SIGUSR1"
	case "139":
		return "SIGSEGV"
	case "140":
		return "SIGUSR2"
	case "141":
		return "SIGPIPE"
	case "142":
		return "SIGALRM"
	case "143":
		return "SIGTERM"
	case "145":
		return "SIGCHLD"
	case "146":
		return "SIGCONT"
	case "147":
		return "SIGSTOP"
	case "148":
		return "SIGTSTP"
	case "149":
		return "SIGTTIN"
	case "150":
		return "SIGTTOU"

	// Anything else is unknown
	default:
		return "UNK"
	}
}

// Checks for the return code.
func (c *Car) isOk() (ret bool) {
	_, argsExist := c.Params["args"]

	if !argsExist || c.Params["args"] == "0" {
		ret = true
	} else {
		ret = false
	}

	return
}

// Init initializes the car.
func (c *Car) Init() {
	defaultErrorBg := c.Setting("GBT_CAR_BG", "red")
	defaultErrorFg := c.Setting("GBT_CAR_FG", "light_gray")
	defaultErrorFm := c.Setting("GBT_CAR_FM", "none")
	defaultOkBg := c.Setting("GBT_CAR_BG", "green")
	defaultOkFg := c.Setting("GBT_CAR_FG", "light_gray")
	defaultOkFm := c.Setting("GBT_CAR_FM", "none")
	defaultRootBg := defaultErrorBg
	defaultRootFg := defaultErrorFg
	defaultRootFm := defaultErrorFm
	defaultSep := "\000"

	defaultDetailsFormat := " {{ Signal }}"
	defaultSymbolFormat := "{{ Error }}"
	defaultCodeText := "?"

	if val, ok := c.Params["args"]; ok {
		defaultCodeText = val.(string)
	}

	if c.isOk() {
		defaultRootBg = defaultOkBg
		defaultRootFg = defaultOkFg
		defaultRootFm = defaultOkFm
		defaultDetailsFormat = ""
		defaultSymbolFormat = "{{ Ok }}"
	} else {
		defaultDetailsFormat = c.Setting(
			"GBT_CAR_STATUS_DETAILS_FORMAT", defaultDetailsFormat)
	}

	c.Model = map[string]car.ModelElement{
		"root": {
			Bg:   c.Setting("GBT_CAR_STATUS_BG", defaultRootBg),
			Fg:   c.Setting("GBT_CAR_STATUS_FG", defaultRootFg),
			Fm:   c.Setting("GBT_CAR_STATUS_FM", defaultRootFm),
			Text: c.Setting("GBT_CAR_STATUS_FORMAT", " {{ Symbol }} "),
		},
		"Error": {
			Bg: c.Setting(
				"GBT_CAR_STATUS_ERROR_BG", c.Setting(
					"GBT_CAR_STATUS_SYMBOL_BG", c.Setting(
						"GBT_CAR_STATUS_BG", defaultErrorBg))),
			Fg: c.Setting(
				"GBT_CAR_STATUS_ERROR_FG", c.Setting(
					"GBT_CAR_STATUS_SYMBOL_FG", c.Setting(
						"GBT_CAR_STATUS_FG", defaultErrorFg))),
			Fm: c.Setting(
				"GBT_CAR_STATUS_ERROR_FM", c.Setting(
					"GBT_CAR_STATUS_SYMBOL_FM", c.Setting(
						"GBT_CAR_STATUS_FM", defaultErrorFm))),
			Text: c.Setting("GBT_CAR_STATUS_ERROR_TEXT", "\u2718"),
		},
		"Ok": {
			Bg: c.Setting(
				"GBT_CAR_STATUS_OK_BG", c.Setting(
					"GBT_CAR_STATUS_SYMBOL_BG", c.Setting(
						"GBT_CAR_STATUS_BG", defaultOkBg))),
			Fg: c.Setting(
				"GBT_CAR_STATUS_OK_FG", c.Setting(
					"GBT_CAR_STATUS_SYMBOL_FG", c.Setting(
						"GBT_CAR_STATUS_FG", defaultOkFg))),
			Fm: c.Setting(
				"GBT_CAR_STATUS_OK_FM", c.Setting(
					"GBT_CAR_STATUS_SYMBOL_FM", c.Setting(
						"GBT_CAR_STATUS_FM", defaultOkFm))),
			Text: c.Setting("GBT_CAR_STATUS_OK_TEXT", "\u2714"),
		},
		"Symbol": {
			Bg: c.Setting(
				"GBT_CAR_STATUS_SYMBOL_BG", c.Setting(
					"GBT_CAR_STATUS_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_STATUS_SYMBOL_FG", c.Setting(
					"GBT_CAR_STATUS_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_STATUS_SYMBOL_FM", c.Setting(
					"GBT_CAR_STATUS_FM", defaultRootFm)),
			Text: c.Setting(
				"GBT_CAR_STATUS_SYMBOL_FORMAT", defaultSymbolFormat),
		},
		"Details": {
			Bg: c.Setting(
				"GBT_CAR_STATUS_DETAILS_BG", c.Setting(
					"GBT_CAR_STATUS_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_STATUS_DETAILS_FG", c.Setting(
					"GBT_CAR_STATUS_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_STATUS_DETAILS_FM", c.Setting(
					"GBT_CAR_STATUS_FM", defaultRootFm)),
			Text: defaultDetailsFormat,
		},
		"Code": {
			Bg: c.Setting(
				"GBT_CAR_STATUS_CODE_BG", c.Setting(
					"GBT_CAR_STATUS_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_STATUS_CODE_FG", c.Setting(
					"GBT_CAR_STATUS_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_STATUS_CODE_FM", c.Setting(
					"GBT_CAR_STATUS_FM", defaultRootFm)),
			Text: c.Setting(
				"GBT_CAR_STATUS_CODE_TEXT", defaultCodeText),
		},
		"Signal": {
			Bg: c.Setting(
				"GBT_CAR_STATUS_SIGNAL_BG", c.Setting(
					"GBT_CAR_STATUS_BG", defaultRootBg)),
			Fg: c.Setting(
				"GBT_CAR_STATUS_SIGNAL_FG", c.Setting(
					"GBT_CAR_STATUS_FG", defaultRootFg)),
			Fm: c.Setting(
				"GBT_CAR_STATUS_SIGNAL_FM", c.Setting(
					"GBT_CAR_STATUS_FM", defaultRootFm)),
			Text: c.Setting(
				"GBT_CAR_STATUS_SIGNAL_TEXT", c.getSignal()),
		},
		"Sep": {
			Bg: c.Setting(
				"GBT_CAR_STATUS_SEP_BG", c.Setting(
					"GBT_SEPARATOR_BG", defaultSep)),
			Fg: c.Setting(
				"GBT_CAR_STATUS_SEP_FG", c.Setting(
					"GBT_SEPARATOR_FG", defaultSep)),
			Fm: c.Setting(
				"GBT_CAR_STATUS_SEP_FM", c.Setting(
					"GBT_SEPARATOR_FM", defaultSep)),
			Text: c.Setting(
				"GBT_CAR_STATUS_SEP", c.Setting(
					"GBT_CAR_STATUS_SEP_TEXT", c.Setting(
						"GBT_SEPARATOR", defaultSep))),
		},
	}

	if c.isOk() {
		c.Display = c.SettingBool("GBT_CAR_STATUS_DISPLAY", false)
	} else {
		c.Display = c.SettingBool("GBT_CAR_STATUS_DISPLAY", true)
	}

	c.Wrap = c.SettingBool("GBT_CAR_STATUS_WRAP", false)
}
