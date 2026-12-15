package config

import (
	"os"
	"os/exec"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
)

func mapLookup(m map[string]string) Lookup {
	return func(key string) (string, bool) {
		val, ok := m[key]

		return val, ok
	}
}

func TestPath(t *testing.T) {
	tests := []struct {
		env      map[string]string
		goos     string
		expected string
	}{
		{
			env:      map[string]string{"GBT_CONFIG": "/my/gbt.yaml", "HOME": "/home/me"},
			goos:     "linux",
			expected: "/my/gbt.yaml",
		},
		{
			env:      map[string]string{"GBT_CONFIG": "", "HOME": "/home/me"},
			goos:     "linux",
			expected: "",
		},
		{
			env:      map[string]string{"XDG_CONFIG_HOME": "/xdg", "HOME": "/home/me"},
			goos:     "linux",
			expected: filepath.Join("/xdg", "gbt", "config.yaml"),
		},
		{
			env:      map[string]string{"HOME": "/home/me"},
			goos:     "darwin",
			expected: filepath.Join("/home/me", ".config", "gbt", "config.yaml"),
		},
		{
			env:      map[string]string{"APPDATA": "/appdata", "USERPROFILE": "/users/me"},
			goos:     "windows",
			expected: filepath.Join("/appdata", "gbt", "config.yaml"),
		},
		{
			env:      map[string]string{"USERPROFILE": "/users/me"},
			goos:     "windows",
			expected: filepath.Join("/users/me", ".config", "gbt", "config.yaml"),
		},
		{
			env:      map[string]string{},
			goos:     "linux",
			expected: "",
		},
	}

	for i, test := range tests {
		if found := Path(mapLookup(test.env), test.goos); found != test.expected {
			t.Errorf("Test [%d]: Expected path %q, found %q.", i, test.expected, found)
		}
	}
}

func TestParse(t *testing.T) {
	tests := []struct {
		yaml     string
		expected map[string]string
	}{
		{
			yaml:     "",
			expected: map[string]string{},
		},
		{
			yaml:     "# Only a comment\n",
			expected: map[string]string{},
		},
		{
			yaml:     "~\n",
			expected: map[string]string{},
		},
		{
			yaml: `
cars: [status, dir, customFoo]
rcars:
  - time
separator:
  value: ""
  bg: red
force_higher_colors: true
car:
  bg: 033
  dir:
    depth: 2
    homesign: "~"
    display: false
    sep: "|"
    unset: null
  customFoo:
    text:
      cmd: echo 'a'
`,
			expected: map[string]string{
				"GBT_CARS":                   "status, dir, customFoo",
				"GBT_RCARS":                  "time",
				"GBT_SEPARATOR":              "",
				"GBT_SEPARATOR_BG":           "red",
				"GBT_FORCE_HIGHER_COLORS":    "1",
				"GBT_CAR_BG":                 "033",
				"GBT_CAR_DIR_DEPTH":          "2",
				"GBT_CAR_DIR_HOMESIGN":       "~",
				"GBT_CAR_DIR_DISPLAY":        "0",
				"GBT_CAR_DIR_SEP":            "|",
				"GBT_CAR_CUSTOMFOO_TEXT_CMD": "echo 'a'",
			},
		},
		{
			yaml: `
colors: &colors
  bg: red
  fg: white
car:
  dir: *colors
`,
			expected: map[string]string{
				"GBT_COLORS_BG":  "red",
				"GBT_COLORS_FG":  "white",
				"GBT_CAR_DIR_BG": "red",
				"GBT_CAR_DIR_FG": "white",
			},
		},
	}

	for i, test := range tests {
		found, err := Parse([]byte(test.yaml))

		if err != nil {
			t.Errorf("Test [%d]: Unexpected error: %s", i, err)
		} else if !reflect.DeepEqual(found, test.expected) {
			t.Errorf("Test [%d]: Expected %v, found %v.", i, test.expected, found)
		}
	}
}

func TestParseErrors(t *testing.T) {
	tests := []struct {
		yaml     string
		expected string
	}{
		{
			yaml:     "car: [",
			expected: "did not find expected node content",
		},
		{
			yaml:     "- a\n- b\n",
			expected: "line 1: the config must be a mapping",
		},
		{
			yaml:     "car:\n  dir-x: 1\n",
			expected: `line 2: invalid key "dir-x"`,
		},
		{
			yaml:     "car:\n  ? [a]\n  : 1\n",
			expected: `line 2: invalid key ""`,
		},
		{
			yaml:     "value: 1\n",
			expected: `line 1: key "value" is not allowed at the top level`,
		},
		{
			yaml:     "cars:\n  - [a]\n",
			expected: `line 2: list "cars" can contain only scalars`,
		},
		{
			yaml:     "car:\n  dir:\n    sep:\n      value: 1\n      bg-x: 2\n",
			expected: `line 5: invalid key "bg-x"`,
		},
	}

	for i, test := range tests {
		_, err := Parse([]byte(test.yaml))

		if err == nil {
			t.Errorf("Test [%d]: Expected error %q, found none.", i, test.expected)
		} else if !strings.Contains(err.Error(), test.expected) {
			t.Errorf("Test [%d]: Expected error %q, found %q.", i, test.expected, err)
		}
	}
}

func TestLoad(t *testing.T) {
	dir := t.TempDir()

	valid := filepath.Join(dir, "valid.yaml")
	invalid := filepath.Join(dir, "invalid.yaml")

	if err := os.WriteFile(valid, []byte("cars: [dir]\n"), 0o600); err != nil {
		t.Fatal(err)
	}

	if err := os.WriteFile(invalid, []byte("- dir\n"), 0o600); err != nil {
		t.Fatal(err)
	}

	if m, err := Load(""); err != nil || len(m) != 0 {
		t.Errorf("Expected empty settings for no path, found %v and %v.", m, err)
	}

	if m, err := Load(filepath.Join(dir, "missing.yaml")); err != nil || len(m) != 0 {
		t.Errorf("Expected empty settings for a missing file, found %v and %v.", m, err)
	}

	if m, err := Load(valid); err != nil || m["GBT_CARS"] != "dir" {
		t.Errorf("Expected GBT_CARS=dir, found %v and %v.", m, err)
	}

	if _, err := Load(invalid); err == nil || !strings.HasPrefix(err.Error(), invalid+": ") {
		t.Errorf("Expected an error prefixed with the path, found %v.", err)
	}

	if _, err := Load(dir); err == nil {
		t.Error("Expected an error when reading a directory, found none.")
	}
}

func TestExport(t *testing.T) {
	m := map[string]string{
		"GBT_CARS":     "dir, git",
		"GBT_CAR_TEXT": "it's",
	}

	found, err := Export(m, "bash")
	expected := `[ -n "${GBT_CARS+x}" ] || export GBT_CARS='dir, git'
[ -n "${GBT_CAR_TEXT+x}" ] || export GBT_CAR_TEXT='it'\''s'
`

	if err != nil || found != expected {
		t.Errorf("Expected bash export %q, found %q (%v).", expected, found, err)
	}

	found, err = Export(m, "pwsh")
	expected = `if ($null -eq $env:GBT_CARS) { $env:GBT_CARS = 'dir, git' }
if ($null -eq $env:GBT_CAR_TEXT) { $env:GBT_CAR_TEXT = 'it''s' }
`

	if err != nil || found != expected {
		t.Errorf("Expected pwsh export %q, found %q (%v).", expected, found, err)
	}

	if _, err := Export(m, "fish"); err == nil {
		t.Error("Expected an error for an unsupported shell, found none.")
	}
}

// Checks the Bash export can be evaluated and keeps the existing env vars.
func TestExportBash(t *testing.T) {
	bash, err := exec.LookPath("bash")
	if err != nil {
		t.Skip("bash not found")
	}

	code, _ := Export(map[string]string{
		"GBT_A": "it's $HOME `x`",
		"GBT_B": "new",
	}, "bash")

	cmd := exec.Command(bash, "-c", code+`printf '%s|%s' "$GBT_A" "$GBT_B"`)
	cmd.Env = []string{"GBT_B=old"}

	out, err := cmd.Output()
	if err != nil {
		t.Fatal(err)
	}

	if expected := "it's $HOME `x`|old"; string(out) != expected {
		t.Errorf("Expected %q, found %q.", expected, out)
	}
}
