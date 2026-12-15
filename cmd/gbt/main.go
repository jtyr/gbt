// Package main implements the gbt command which prints the shell prompt.
package main

import (
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
	"regexp"
	"runtime"
	"strings"

	awsCar "github.com/jtyr/gbt/pkg/cars/aws"
	azureCar "github.com/jtyr/gbt/pkg/cars/azure"
	customCar "github.com/jtyr/gbt/pkg/cars/custom"
	dirCar "github.com/jtyr/gbt/pkg/cars/dir"
	exectimeCar "github.com/jtyr/gbt/pkg/cars/exectime"
	gcpCar "github.com/jtyr/gbt/pkg/cars/gcp"
	gitCar "github.com/jtyr/gbt/pkg/cars/git"
	hostnameCar "github.com/jtyr/gbt/pkg/cars/hostname"
	kubectlCar "github.com/jtyr/gbt/pkg/cars/kubectl"
	osCar "github.com/jtyr/gbt/pkg/cars/os"
	pyvirtenvCar "github.com/jtyr/gbt/pkg/cars/pyvirtenv"
	signCar "github.com/jtyr/gbt/pkg/cars/sign"
	statusCar "github.com/jtyr/gbt/pkg/cars/status"
	timeCar "github.com/jtyr/gbt/pkg/cars/time"

	"github.com/jtyr/gbt/pkg/core/car"
	"github.com/jtyr/gbt/pkg/core/config"
	"github.com/jtyr/gbt/pkg/core/settings"
)

// Cars interface for methods from the core.car package.
type Cars interface {
	Init()
	Format() string
	SetParamStr(string, string)
	SetSettings(*settings.Settings)
	GetColor(string, bool) string
	GetFormat(string, bool) string
	DecorateElement(element, bg, fg, fm, text string) string
	GetModel() map[string]car.ModelElement
	GetDisplay() bool
	GetWrap() bool
}

var (
	build   string
	version string
)

// buildPrompt returns the prompt composed of the cars.
func buildPrompt(s *settings.Settings, cars []Cars, right bool) string {
	var w strings.Builder

	prevBg := "\000"
	prevDisplay := true
	fakeCar := car.Car{Settings: s}
	defaultSeparator := s.Get("GBT_SEPARATOR", "\ue0b0")

	if right {
		defaultSeparator = s.Get("GBT_RSEPARATOR", "\ue0b2")
	}

	if !right && s.Get("GBT_BEGINNING_TEXT", "") != "" {
		w.WriteString(fakeCar.DecorateElement(
			"",
			fakeCar.GetColor(s.Get("GBT_BEGINNING_BG", "default"), false),
			fakeCar.GetColor(s.Get("GBT_BEGINNING_FG", "default"), true),
			fakeCar.GetFormat(s.Get("GBT_BEGINNING_FM", "none"), false),
			s.Get("GBT_BEGINNING_TEXT", "")))
	}

	for _, c := range cars {
		c.SetSettings(s)
		c.Init()

		cModel := c.GetModel()
		cDisplay := c.GetDisplay()

		if cDisplay {
			cWrap := c.GetWrap()
			cSep := cModel["Sep"]

			separator := defaultSeparator

			if cSep.Text != "\000" {
				separator = cSep.Text
			}

			w.WriteString(fakeCar.GetColor("RESETALL", false))

			if prevBg != "\000" && prevDisplay {
				bg := c.GetColor(cModel["root"].Bg, false)
				fg := c.GetColor(cModel["root"].Bg, true)
				fm := ""

				if cWrap {
					bg = c.GetColor("default", false)
					fg = c.GetColor("default", true)
				}

				if right {
					bg = c.GetColor(prevBg, false)
				} else {
					fg = c.GetColor(prevBg, true)
				}

				if cSep.Bg != "\000" {
					bg = c.GetColor(cSep.Bg, false)
				}

				if cSep.Fg != "\000" {
					fg = c.GetColor(cSep.Fg, true)
				}

				if cSep.Fm != "\000" {
					fm = c.GetFormat(cSep.Fm, false)
				}

				w.WriteString(c.DecorateElement(
					"",
					bg,
					fg,
					fm,
					separator))

				if cWrap {
					w.WriteString("\n")
				}
			}

			prevBg = cModel["root"].Bg
			prevDisplay = cDisplay

			w.WriteString(c.Format())
		}
	}

	w.WriteString(fakeCar.GetColor("RESETALL", false))

	return w.String()
}

// getCars returns the cars listed in the settings in the given order.
func getCars(s *settings.Settings, right bool, statusArg string) []Cars {
	carsStr := s.Get("GBT_CARS", "status, os, hostname, dir, git, sign")

	if right {
		carsStr = s.Get("GBT_RCARS", "time")
	}

	reCarSplit := regexp.MustCompile(`\s*,\s*`)
	carsNames := reCarSplit.Split(strings.ToLower(carsStr), -1)
	cars := []Cars{}

	for _, cn := range carsNames {
		cn = strings.TrimSpace(cn)

		var c Cars

		switch {
		case strings.HasPrefix(cn, "custom"):
			c = &customCar.Car{}
			c.SetParamStr("name", cn[len("custom"):])
		case cn == "aws":
			c = &awsCar.Car{}
		case cn == "azure":
			c = &azureCar.Car{}
		case cn == "dir":
			c = &dirCar.Car{}
		case cn == "exectime":
			c = &exectimeCar.Car{}
		case cn == "gcp":
			c = &gcpCar.Car{}
		case cn == "git":
			c = &gitCar.Car{}
		case cn == "hostname":
			c = &hostnameCar.Car{}
		case cn == "kubectl":
			c = &kubectlCar.Car{}
		case cn == "os":
			c = &osCar.Car{}
		case cn == "pyvirtenv":
			c = &pyvirtenvCar.Car{}
		case cn == "sign":
			c = &signCar.Car{}
		case cn == "status":
			c = &statusCar.Car{}

			if statusArg != "" {
				c.SetParamStr("args", statusArg)
			}
		case cn == "time":
			c = &timeCar.Car{}
		default:
			continue
		}

		cars = append(cars, c)
	}

	return cars
}

// run runs GBT with the command line arguments (including the command name)
// and the env vars and returns the exit code.
func run(args []string, env settings.Lookup, stdout, stderr io.Writer) int {
	var argsHelp, argsVersion, argsRight bool
	var argsExport string

	fs := flag.NewFlagSet(args[0], flag.ContinueOnError)
	fs.SetOutput(stderr)
	fs.BoolVar(&argsHelp, "help", false, "show this help message and exit")
	fs.BoolVar(&argsVersion, "version", false, "show version and exit")
	fs.BoolVar(&argsRight, "right", false, "compose right hand site prompt")
	fs.StringVar(&argsExport, "export", "", "print the settings from the config file as shell code\n(bash, zsh, sh, pwsh, powershell)")

	if err := fs.Parse(args[1:]); err != nil {
		if errors.Is(err, flag.ErrHelp) {
			return 0
		}

		return 2
	}

	// Settings from the env vars take precedence over the config file
	cfg, err := config.Load(config.Path(config.Lookup(env), runtime.GOOS))
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "gbt: config: %s\n", err)

		if argsExport != "" {
			return 1
		}
	}

	s := settings.New(env, settings.MapLookup(cfg))

	var out string

	switch {
	case argsHelp:
		var usage strings.Builder

		fs.SetOutput(&usage)
		fs.PrintDefaults()

		out = fmt.Sprintf("Usage of %s:\n%s", args[0], usage.String())
	case argsVersion && (version == "" || build == ""):
		out = "GBT version wasn't provided at the build time.\n"
	case argsVersion:
		out = fmt.Sprintf("GBT version %s, build %s\n", version, build)
	case argsExport != "":
		if out, err = config.Export(cfg, argsExport); err != nil {
			_, _ = fmt.Fprintf(stderr, "gbt: %s\n", err)

			return 2
		}
	default:
		out = buildPrompt(s, getCars(s, argsRight, fs.Arg(0)), argsRight)
	}

	if _, err := io.WriteString(stdout, out); err != nil {
		return 1
	}

	return 0
}

func main() {
	os.Exit(run(os.Args, os.LookupEnv, os.Stdout, os.Stderr))
}
