package main

import (
	"bytes"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"

	customCar "github.com/jtyr/gbt/pkg/cars/custom"
	statusCar "github.com/jtyr/gbt/pkg/cars/status"
	timeCar "github.com/jtyr/gbt/pkg/cars/time"
	"github.com/jtyr/gbt/pkg/core/settings"
)

// runGbt runs GBT with the arguments and settings and returns the exit code,
// stdout and stderr.
func runGbt(t *testing.T, args []string, s map[string]string) (int, string, string) {
	t.Helper()

	var stdout, stderr bytes.Buffer

	rc := run(append([]string{"gbt"}, args...), settings.MapLookup(s), &stdout, &stderr)

	return rc, stdout.String(), stderr.String()
}

func TestRunPrompt(t *testing.T) {
	twoCars := map[string]string{
		"GBT_SHELL":              "plain",
		"GBT_CARS":               "customA, customB",
		"GBT_RCARS":              "customA, customB",
		"GBT_CAR_CUSTOMA_FORMAT": "a",
		"GBT_CAR_CUSTOMB_FORMAT": "b",
	}

	with := func(extra map[string]string) map[string]string {
		s := map[string]string{}

		for k, v := range twoCars {
			s[k] = v
		}

		for k, v := range extra {
			s[k] = v
		}

		return s
	}

	tests := []struct {
		name     string
		args     []string
		settings map[string]string
		expected string
	}{
		{
			name:     "left",
			settings: twoCars,
			expected: "\x1b[0m\x1b[48;5;130m\x1b[38;5;231ma\x1b[0m\x1b[48;5;130m\x1b[38;5;130m\x1b[48;5;130m\x1b[38;5;231mb\x1b[0m",
		},
		{
			name:     "right",
			args:     []string{"-right"},
			settings: twoCars,
			expected: "\x1b[0m\x1b[48;5;130m\x1b[38;5;231ma\x1b[0m\x1b[48;5;130m\x1b[38;5;130m\x1b[48;5;130m\x1b[38;5;231mb\x1b[0m",
		},
		{
			name: "beginning, wrap and separator",
			settings: with(map[string]string{
				"GBT_BEGINNING_TEXT":       "x",
				"GBT_BEGINNING_BG":         "red",
				"GBT_CAR_CUSTOMB_WRAP":     "1",
				"GBT_CAR_CUSTOMB_SEP_TEXT": ">",
				"GBT_CAR_CUSTOMB_SEP_BG":   "blue",
				"GBT_CAR_CUSTOMB_SEP_FG":   "green",
				"GBT_CAR_CUSTOMB_SEP_FM":   "bold",
			}),
			expected: "\x1b[48;5;124m\x1b[39mx\x1b[0m\x1b[48;5;130m\x1b[38;5;231ma\x1b[0m\x1b[48;5;19m\x1b[38;5;34m\x1b[1m>\n\x1b[48;5;130m\x1b[38;5;231mb\x1b[0m",
		},
		{
			name:     "hidden car",
			settings: with(map[string]string{"GBT_CAR_CUSTOMA_DISPLAY": "0"}),
			expected: "\x1b[0m\x1b[48;5;130m\x1b[38;5;231mb\x1b[0m",
		},
		{
			name: "status with error and unknown car",
			args: []string{"1"},
			settings: map[string]string{
				"GBT_SHELL":             "plain",
				"GBT_CARS":              "Status, Unknown",
				"GBT_CAR_STATUS_FORMAT": "s",
			},
			expected: "\x1b[0m\x1b[48;5;124m\x1b[38;5;248ms\x1b[0m",
		},
		{
			name:     "status without error",
			args:     []string{"0"},
			settings: map[string]string{"GBT_SHELL": "plain", "GBT_CARS": "status"},
			expected: "\x1b[0m",
		},
	}

	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			rc, stdout, stderr := runGbt(t, test.args, test.settings)

			if rc != 0 || stderr != "" {
				t.Errorf("Expected rc 0 and no stderr, found rc %d and stderr %q.", rc, stderr)
			}

			if stdout != test.expected {
				t.Errorf("Expected %q, found %q.", test.expected, stdout)
			}
		})
	}
}

func TestRunFlags(t *testing.T) {
	tests := []struct {
		name           string
		args           []string
		version        string
		build          string
		expectedRc     int
		expectedStdout string
		expectedStderr string
	}{
		{
			name:           "help",
			args:           []string{"-help"},
			expectedStdout: "Usage of gbt:\n",
		},
		{
			name:           "short help",
			args:           []string{"-h"},
			expectedStderr: "Usage of gbt:\n",
		},
		{
			name:           "version not provided",
			args:           []string{"-version"},
			expectedStdout: "GBT version wasn't provided at the build time.\n",
		},
		{
			name:           "version",
			args:           []string{"-version"},
			version:        "1.2.3",
			build:          "abcdef",
			expectedStdout: "GBT version 1.2.3, build abcdef\n",
		},
		{
			name:           "unknown flag",
			args:           []string{"-unknown"},
			expectedRc:     2,
			expectedStderr: "flag provided but not defined: -unknown\n",
		},
	}

	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			version, build = test.version, test.build

			t.Cleanup(func() { version, build = "", "" })

			rc, stdout, stderr := runGbt(t, test.args, nil)

			if rc != test.expectedRc {
				t.Errorf("Expected rc %d, found %d.", test.expectedRc, rc)
			}

			if !strings.HasPrefix(stdout, test.expectedStdout) || (test.expectedStdout == "" && stdout != "") {
				t.Errorf("Expected stdout to start with %q, found %q.", test.expectedStdout, stdout)
			}

			if !strings.HasPrefix(stderr, test.expectedStderr) || (test.expectedStderr == "" && stderr != "") {
				t.Errorf("Expected stderr to start with %q, found %q.", test.expectedStderr, stderr)
			}
		})
	}
}

func TestGetCars(t *testing.T) {
	s := settings.FromMap(map[string]string{"GBT_CARS": " Status , unknown, customFoo,time"})
	cars := getCars(s, false, "1")

	if len(cars) != 3 {
		t.Fatalf("Expected 3 cars, found %d.", len(cars))
	}

	if c, ok := cars[0].(*statusCar.Car); !ok || c.Params["args"] != "1" {
		t.Errorf("Expected status car with args '1', found %#v.", cars[0])
	}

	if c, ok := cars[1].(*customCar.Car); !ok || c.Params["name"] != "foo" {
		t.Errorf("Expected custom car named 'foo', found %#v.", cars[1])
	}

	if _, ok := cars[2].(*timeCar.Car); !ok {
		t.Errorf("Expected time car, found %#v.", cars[2])
	}
}

func TestGetCarsDefaults(t *testing.T) {
	s := settings.FromMap(nil)

	if n := len(getCars(s, false, "")); n != 6 {
		t.Errorf("Expected 6 default cars, found %d.", n)
	}

	if cars := getCars(s, true, ""); len(cars) != 1 {
		t.Errorf("Expected 1 default right car, found %d.", len(cars))
	} else if _, ok := cars[0].(*timeCar.Car); !ok {
		t.Errorf("Expected time car, found %#v.", cars[0])
	}
}

func TestRunConfig(t *testing.T) {
	dir := t.TempDir()
	valid := filepath.Join(dir, "valid.yaml")
	invalid := filepath.Join(dir, "invalid.yaml")

	if err := os.WriteFile(valid, []byte("cars: [customA, customB]\ncar:\n  customA:\n    format: a\n  customB:\n    format: b\n"), 0o600); err != nil {
		t.Fatal(err)
	}

	if err := os.WriteFile(invalid, []byte("- a\n"), 0o600); err != nil {
		t.Fatal(err)
	}

	if err := os.MkdirAll(filepath.Join(dir, "gbt"), 0o700); err != nil {
		t.Fatal(err)
	}

	if err := os.WriteFile(filepath.Join(dir, "gbt", "config.yaml"), []byte("cars: customA\ncar:\n  customA:\n    format: xdg\n"), 0o600); err != nil {
		t.Fatal(err)
	}

	reEscape := regexp.MustCompile("\x1b\\[[0-9;]*m")

	tests := []struct {
		name           string
		args           []string
		settings       map[string]string
		expectedRc     int
		expectedStdout string
		expectedStderr string
	}{
		{
			name:           "prompt from config",
			settings:       map[string]string{"GBT_CONFIG": valid, "GBT_SHELL": "plain", "GBT_SEPARATOR": "|"},
			expectedStdout: "a|b",
		},
		{
			name:           "env takes precedence",
			settings:       map[string]string{"GBT_CONFIG": valid, "GBT_SHELL": "plain", "GBT_SEPARATOR": "|", "GBT_CAR_CUSTOMB_FORMAT": "env"},
			expectedStdout: "a|env",
		},
		{
			name:           "config in the XDG directory",
			settings:       map[string]string{"XDG_CONFIG_HOME": dir, "GBT_SHELL": "plain"},
			expectedStdout: "xdg",
		},
		{
			name:     "export",
			args:     []string{"-export", "bash"},
			settings: map[string]string{"GBT_CONFIG": valid},
			expectedStdout: "[ -n \"${GBT_CARS+x}\" ] || export GBT_CARS='customA, customB'\n" +
				"[ -n \"${GBT_CAR_CUSTOMA_FORMAT+x}\" ] || export GBT_CAR_CUSTOMA_FORMAT='a'\n" +
				"[ -n \"${GBT_CAR_CUSTOMB_FORMAT+x}\" ] || export GBT_CAR_CUSTOMB_FORMAT='b'\n",
		},
		{
			name:           "export unsupported shell",
			args:           []string{"-export", "fish"},
			settings:       map[string]string{"GBT_CONFIG": valid},
			expectedRc:     2,
			expectedStderr: "gbt: unsupported shell \"fish\"",
		},
		{
			name:           "invalid config",
			settings:       map[string]string{"GBT_CONFIG": invalid, "GBT_SHELL": "plain", "GBT_CARS": "customA", "GBT_CAR_CUSTOMA_FORMAT": "x"},
			expectedStdout: "x",
			expectedStderr: "gbt: config: " + invalid + ": line 1: the config must be a mapping\n",
		},
		{
			name:           "export invalid config",
			args:           []string{"-export", "bash"},
			settings:       map[string]string{"GBT_CONFIG": invalid},
			expectedRc:     1,
			expectedStderr: "gbt: config: ",
		},
	}

	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			rc, stdout, stderr := runGbt(t, test.args, test.settings)
			stdout = reEscape.ReplaceAllString(stdout, "")

			if rc != test.expectedRc {
				t.Errorf("Expected rc %d, found %d.", test.expectedRc, rc)
			}

			if stdout != test.expectedStdout {
				t.Errorf("Expected stdout %q, found %q.", test.expectedStdout, stdout)
			}

			if !strings.HasPrefix(stderr, test.expectedStderr) || (test.expectedStderr == "" && stderr != "") {
				t.Errorf("Expected stderr to start with %q, found %q.", test.expectedStderr, stderr)
			}
		})
	}
}
