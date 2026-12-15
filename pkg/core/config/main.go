// Package config loads the GBT settings from a YAML config file.
//
// The config file mirrors the names of the env vars. The keys of nested
// mappings are joined with an underscore, uppercased and prefixed with GBT_:
//
//	car:
//	  dir:
//	    depth: 2      # GBT_CAR_DIR_DEPTH=2
//
// Lists are joined with a comma, booleans become 1 or 0 and the special key
// "value" sets the variable of its parent mapping:
//
//	cars: [dir, git]  # GBT_CARS=dir, git
//	separator:
//	  value: "|"      # GBT_SEPARATOR=|
//	  bg: red         # GBT_SEPARATOR_BG=red
package config

import (
	"bytes"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"

	"go.yaml.in/yaml/v3"
)

// Lookup returns the value of an env var and whether it was found.
type Lookup func(key string) (string, bool)

// valueKey is the key which sets the variable of its parent mapping.
const valueKey = "value"

var reKey = regexp.MustCompile(`^[A-Za-z0-9]+(_[A-Za-z0-9]+)*$`)

// Path returns the path of the config file. It's the value of GBT_CONFIG if
// set (an empty value disables the config file), otherwise gbt/config.yaml in
// the XDG config directory (or %APPDATA% on Windows).
func Path(env Lookup, goos string) string {
	if val, ok := env("GBT_CONFIG"); ok {
		return val
	}

	if val, ok := env("XDG_CONFIG_HOME"); ok && val != "" {
		return filepath.Join(val, "gbt", "config.yaml")
	}

	if goos == "windows" {
		if val, ok := env("APPDATA"); ok && val != "" {
			return filepath.Join(val, "gbt", "config.yaml")
		}
	}

	for _, key := range []string{"HOME", "USERPROFILE"} {
		if val, ok := env(key); ok && val != "" {
			return filepath.Join(val, ".config", "gbt", "config.yaml")
		}
	}

	return ""
}

// Load reads the config file and returns the settings named as env vars. A
// missing file isn't an error.
func Load(path string) (map[string]string, error) {
	if path == "" {
		return map[string]string{}, nil
	}

	data, err := os.ReadFile(path)
	if errors.Is(err, fs.ErrNotExist) {
		return map[string]string{}, nil
	} else if err != nil {
		return nil, err
	}

	m, err := Parse(data)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}

	return m, nil
}

// Parse parses the YAML config and returns the settings named as env vars.
func Parse(data []byte) (map[string]string, error) {
	m := map[string]string{}

	var doc yaml.Node

	if err := yaml.Unmarshal(data, &doc); err != nil {
		return nil, err
	}

	// Empty document
	if len(doc.Content) == 0 {
		return m, nil
	}

	root := resolve(doc.Content[0])

	if root.Kind == yaml.ScalarNode && root.Tag == "!!null" {
		return m, nil
	}

	if root.Kind != yaml.MappingNode {
		return nil, fmt.Errorf("line %d: the config must be a mapping", root.Line)
	}

	if err := flatten(root, "GBT", true, m); err != nil {
		return nil, err
	}

	return m, nil
}

// resolve returns the node an alias points to.
func resolve(n *yaml.Node) *yaml.Node {
	for n.Kind == yaml.AliasNode {
		n = n.Alias
	}

	return n
}

// flatten adds the settings from the mapping node into the map.
func flatten(n *yaml.Node, name string, top bool, m map[string]string) error {
	for i := 0; i+1 < len(n.Content); i += 2 {
		k := n.Content[i]
		v := resolve(n.Content[i+1])

		if k.Kind != yaml.ScalarNode || !reKey.MatchString(k.Value) {
			return fmt.Errorf("line %d: invalid key %q", k.Line, k.Value)
		}

		key := name + "_" + strings.ToUpper(k.Value)

		if k.Value == valueKey {
			if top {
				return fmt.Errorf("line %d: key %q is not allowed at the top level", k.Line, valueKey)
			}

			key = name
		}

		switch v.Kind {
		case yaml.MappingNode:
			if err := flatten(v, key, false, m); err != nil {
				return err
			}
		case yaml.SequenceNode:
			items := make([]string, 0, len(v.Content))

			for _, item := range v.Content {
				item = resolve(item)

				if item.Kind != yaml.ScalarNode {
					return fmt.Errorf("line %d: list %q can contain only scalars", item.Line, k.Value)
				}

				items = append(items, scalar(item))
			}

			m[key] = strings.Join(items, ", ")
		default:
			// Null means the setting isn't set
			if v.Tag == "!!null" {
				continue
			}

			m[key] = scalar(v)
		}
	}

	return nil
}

// scalar returns the value of the scalar node as an env var value.
func scalar(n *yaml.Node) string {
	if n.Tag == "!!bool" {
		if strings.EqualFold(n.Value, "true") {
			return "1"
		}

		return "0"
	}

	return n.Value
}

// Export returns the shell code which sets the env vars from the config. The
// env vars which are already set are kept so they take precedence over the
// config like in GBT itself.
func Export(m map[string]string, shell string) (string, error) {
	keys := make([]string, 0, len(m))

	for k := range m {
		keys = append(keys, k)
	}

	sort.Strings(keys)

	var b bytes.Buffer

	switch shell {
	case "bash", "zsh", "sh":
		for _, k := range keys {
			fmt.Fprintf(&b, "[ -n \"${%s+x}\" ] || export %s='%s'\n",
				k, k, strings.ReplaceAll(m[k], "'", `'\''`))
		}
	case "pwsh", "powershell":
		for _, k := range keys {
			fmt.Fprintf(&b, "if ($null -eq $env:%s) { $env:%s = '%s' }\n",
				k, k, strings.ReplaceAll(m[k], "'", "''"))
		}
	default:
		return "", fmt.Errorf("unsupported shell %q (supported: bash, zsh, sh, pwsh, powershell)", shell)
	}

	return b.String(), nil
}
