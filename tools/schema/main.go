// Command schema generates the JSON Schema of the GBT config file.
//
// The settings are collected from the names of the env vars used by the Go
// and the Bash implementations. Their descriptions are taken from the README.
//
//	go run ./tools/schema -o schema/config.json
package main

import (
	"bytes"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
)

const schemaID = "https://raw.githubusercontent.com/jtyr/gbt/main/schema/config.json"

// Name of the custom car in the env vars.
const customPrefix = "GBT_CAR_CUSTOM_"

// Names which aren't settings or which can't be set in the config file.
var excluded = map[string]bool{
	"GBT_CAR":               true, // Bash model of the car
	"GBT_CAR_CUSTOM":        true, // Prefix of the custom cars
	"GBT_CAR_EXECTIME_SECS": true, // Set by the exectime shell hook
	"GBT_COLORS":            true, // Bash map of colors
	"GBT_CONFIG":            true, // Path of the config file itself
	"GBT_HIGHER_COLORS":     true, // Bash map of colors
	"GBT_RIGHT":             true, // Set by the shell for the right prompt
}

// Settings which are kept as a single key instead of being split on the
// underscores.
var joined = []string{"force_higher_colors"}

var (
	reGoName       = regexp.MustCompile(`"(GBT_[A-Z0-9][A-Z0-9_]*[A-Z0-9])"`)
	reGoCustom     = regexp.MustCompile(`"%s_([A-Z0-9_]*[A-Z0-9])"`)
	reBashName     = regexp.MustCompile(`\b(GBT_[A-Z0-9][A-Z0-9_]*[A-Z0-9])\b`)
	reBashCustom   = regexp.MustCompile(`\$\{prefix\}_([A-Z0-9_]*[A-Z0-9])`)
	reReadmeName   = regexp.MustCompile("^- `(GBT_[A-Z0-9_]+)(?:='(.*)')?`$")
	reReadmeIndent = regexp.MustCompile(`^  \S`)
)

// doc describes a setting.
type doc struct {
	Default     string
	Description string
}

// node is a key of the config file.
type node struct {
	leaf     bool
	name     string
	children map[string]*node
}

func newNode() *node {
	return &node{children: map[string]*node{}}
}

// add adds the setting with the path of keys into the tree.
func (n *node) add(path []string, name string) {
	if len(path) == 0 {
		n.leaf = true
		n.name = name

		return
	}

	child, ok := n.children[path[0]]
	if !ok {
		child = newNode()
		n.children[path[0]] = child
	}

	child.add(path[1:], name)
}

// keyPath returns the keys of the setting in the config file.
func keyPath(name string) []string {
	key := strings.ToLower(strings.TrimPrefix(name, "GBT_"))

	for _, j := range joined {
		if key == j {
			return []string{key}
		}
	}

	return strings.Split(key, "_")
}

// sourceFiles returns the source files which use the settings.
func sourceFiles(root string) (goFiles, bashFiles []string, err error) {
	for _, pattern := range []string{"cmd/gbt/*.go", "pkg/*/*/*.go"} {
		files, err := filepath.Glob(filepath.Join(root, pattern))
		if err != nil {
			return nil, nil, err
		}

		for _, f := range files {
			if !strings.HasSuffix(f, "_test.go") {
				goFiles = append(goFiles, f)
			}
		}
	}

	for _, pattern := range []string{"sources/gbts/gbts", "sources/gbts/car/*.sh", "sources/exectime/*.sh"} {
		files, err := filepath.Glob(filepath.Join(root, pattern))
		if err != nil {
			return nil, nil, err
		}

		bashFiles = append(bashFiles, files...)
	}

	if len(goFiles) == 0 || len(bashFiles) == 0 {
		return nil, nil, fmt.Errorf("no source files found in %q", root)
	}

	return goFiles, bashFiles, nil
}

// Names returns the names of the settings used in the sources.
func Names(root string) ([]string, error) {
	goFiles, bashFiles, err := sourceFiles(root)
	if err != nil {
		return nil, err
	}

	names := map[string]bool{}

	scan := func(files []string, reName, reCustom *regexp.Regexp) error {
		for _, f := range files {
			data, err := os.ReadFile(f)
			if err != nil {
				return err
			}

			for _, m := range reName.FindAllSubmatch(data, -1) {
				names[string(m[1])] = true
			}

			if filepath.Base(f) == "main.go" && filepath.Base(filepath.Dir(f)) == "custom" ||
				filepath.Base(f) == "custom.sh" {
				for _, m := range reCustom.FindAllSubmatch(data, -1) {
					names[customPrefix+string(m[1])] = true
				}
			}
		}

		return nil
	}

	if err := scan(goFiles, reGoName, reGoCustom); err != nil {
		return nil, err
	}

	if err := scan(bashFiles, reBashName, reBashCustom); err != nil {
		return nil, err
	}

	var ret []string

	for name := range names {
		if !excluded[name] {
			ret = append(ret, name)
		}
	}

	sort.Strings(ret)

	return ret, nil
}

// Docs returns the descriptions of the settings from the README.
func Docs(readme []byte) map[string]doc {
	docs := map[string]doc{}
	lines := strings.Split(string(readme), "\n")

	for i := 0; i < len(lines); i++ {
		m := reReadmeName.FindStringSubmatch(lines[i])
		if m == nil {
			continue
		}

		// The description is the first indented paragraph
		var desc []string

		for j := i + 1; j < len(lines); j++ {
			line := lines[j]

			if line == "" {
				if len(desc) > 0 {
					break
				}

				continue
			}

			if !reReadmeIndent.MatchString(line) || strings.HasPrefix(line, "  ```") {
				break
			}

			desc = append(desc, strings.TrimSpace(line))
		}

		docs[m[1]] = doc{
			Default:     m[2],
			Description: strings.Join(desc, " "),
		}
	}

	return docs
}

// leafSchema returns the schema of the setting value.
func leafSchema(key, name string, docs map[string]doc) map[string]any {
	var s map[string]any

	switch key {
	case "bg", "fg":
		s = map[string]any{"$ref": "#/$defs/color"}
	case "fm":
		s = map[string]any{"$ref": "#/$defs/format"}
	case "display", "wrap", "force_higher_colors":
		s = map[string]any{"$ref": "#/$defs/bool"}
	case "depth", "noncurlen", "precision", "bell":
		s = map[string]any{"type": "integer", "minimum": 0}
	case "cars", "rcars":
		s = map[string]any{"$ref": "#/$defs/cars"}
	default:
		s = map[string]any{"type": []string{"string", "number"}}
	}

	d, ok := docs[name]
	if !ok {
		// E.g. GBT_CAR_DIR_SEP is the same as GBT_CAR_DIR_SEP_TEXT
		d, ok = docs[name+"_TEXT"]
	}

	if ok {
		desc := d.Description

		if d.Default != "" {
			desc = strings.TrimSpace(fmt.Sprintf("%s Default: `%s`", desc, d.Default))
		}

		if desc != "" {
			s["description"] = fmt.Sprintf("%s (%s)", desc, name)
		}
	}

	if _, ok := s["description"]; !ok {
		s["description"] = name
	}

	return s
}

// schema returns the schema of the node.
func (n *node) schema(key string, docs map[string]doc, custom map[string]any) map[string]any {
	if len(n.children) == 0 {
		return leafSchema(key, n.name, docs)
	}

	props := map[string]any{}

	for k, child := range n.children {
		props[k] = child.schema(k, docs, nil)
	}

	obj := map[string]any{
		"type":                 "object",
		"additionalProperties": false,
		"properties":           props,
	}

	if custom != nil {
		obj["patternProperties"] = map[string]any{"^custom[A-Za-z0-9]*$": custom}
	}

	if !n.leaf {
		return obj
	}

	// The setting has nested settings so it can be set as a scalar or as the
	// "value" key of a mapping
	leaf := leafSchema(key, n.name, docs)
	props["value"] = leaf

	return map[string]any{
		"description": leaf["description"],
		"anyOf":       []any{leaf, obj},
	}
}

// Generate returns the JSON Schema of the config file.
func Generate(names []string, docs map[string]doc) ([]byte, error) {
	root := newNode()
	customRoot := newNode()

	for _, name := range names {
		if strings.HasPrefix(name, customPrefix) {
			customRoot.add(keyPath("GBT_"+strings.TrimPrefix(name, customPrefix)), name)
		} else {
			root.add(keyPath(name), name)
		}
	}

	if _, ok := root.children["car"]; !ok {
		return nil, fmt.Errorf("no car settings found")
	}

	custom := customRoot.schema("custom", docs, nil)
	custom["description"] = "Custom car. Its name starts with 'custom' (e.g. customFoo) " +
		"and its settings are named GBT_CAR_CUSTOM<NAME>_* (e.g. GBT_CAR_CUSTOMFOO_TEXT_CMD)."

	props := map[string]any{}

	for k, child := range root.children {
		if k == "car" {
			props[k] = child.schema(k, docs, custom)
		} else {
			props[k] = child.schema(k, docs, nil)
		}
	}

	s := map[string]any{
		"$schema":              "https://json-schema.org/draft/2020-12/schema",
		"$id":                  schemaID,
		"title":                "GBT config",
		"description":          "Config file of GBT (Go Bullet Train). The keys are the names of the env vars split on underscores, e.g. car.dir.depth for GBT_CAR_DIR_DEPTH.",
		"type":                 "object",
		"additionalProperties": false,
		"properties":           props,
		"$defs":                defs(),
	}

	var b bytes.Buffer

	enc := json.NewEncoder(&b)
	enc.SetEscapeHTML(false)
	enc.SetIndent("", "  ")

	if err := enc.Encode(s); err != nil {
		return nil, err
	}

	return b.Bytes(), nil
}

// defs returns the shared definitions of the schema.
func defs() map[string]any {
	formats := "(none|normal|bold|dim|underline|blink|invert|hide|strikeout)"

	return map[string]any{
		"bool": map[string]any{
			"description": "Boolean value (true/false or 1/0).",
			"anyOf": []any{
				map[string]any{"type": "boolean"},
				map[string]any{"enum": []any{0, 1, "0", "1"}},
			},
		},
		"cars": map[string]any{
			"description": "List of cars (e.g. [status, os, hostname, dir, git, sign]).",
			"anyOf": []any{
				map[string]any{"type": "array", "items": map[string]any{"type": "string"}},
				map[string]any{"type": "string"},
			},
		},
		"color": map[string]any{
			"description": "Color name, color number (0-255) or RGB triplet (e.g. 255;0;0).",
			"anyOf": []any{
				map[string]any{"enum": []any{
					"default", "black", "red", "green", "yellow", "blue", "magenta",
					"cyan", "light_gray", "dark_gray", "light_red", "light_green",
					"light_yellow", "light_blue", "light_magenta", "light_cyan", "white",
				}},
				map[string]any{"type": "integer", "minimum": 0, "maximum": 255},
				map[string]any{"type": "string", "pattern": `^([0-9]{1,3}|[0-9]{1,3};[0-9]{1,3};[0-9]{1,3})$`},
			},
		},
		"format": map[string]any{
			"description": "Formatting (none, normal, bold, dim, underline, blink, invert, hide, strikeout) or their combination (e.g. bold,underline).",
			"type":        "string",
			"pattern":     fmt.Sprintf("^%s([ ,]+%s)*$", formats, formats),
		},
	}
}

func run(args []string, stdout, stderr io.Writer) int {
	fs := flag.NewFlagSet(args[0], flag.ContinueOnError)
	fs.SetOutput(stderr)

	root := fs.String("root", ".", "root directory of the repository")
	out := fs.String("o", "", "output file (default stdout)")

	if err := fs.Parse(args[1:]); err != nil {
		return 2
	}

	names, err := Names(*root)
	if err != nil {
		_, _ = fmt.Fprintln(stderr, err)

		return 1
	}

	readme, err := os.ReadFile(filepath.Join(*root, "README.md"))
	if err != nil {
		_, _ = fmt.Fprintln(stderr, err)

		return 1
	}

	data, err := Generate(names, Docs(readme))
	if err != nil {
		_, _ = fmt.Fprintln(stderr, err)

		return 1
	}

	if *out == "" {
		_, err = stdout.Write(data)
	} else {
		err = os.WriteFile(*out, data, 0o644)
	}

	if err != nil {
		_, _ = fmt.Fprintln(stderr, err)

		return 1
	}

	return 0
}

func main() {
	os.Exit(run(os.Args, os.Stdout, os.Stderr))
}
