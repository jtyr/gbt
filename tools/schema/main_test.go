package main

import (
	"bytes"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

const repoRoot = "../.."

// The committed schema must match the sources. Regenerate it with:
//
//	go run ./tools/schema -o schema/config.json
func TestSchemaUpToDate(t *testing.T) {
	var stdout, stderr bytes.Buffer

	if rc := run([]string{"schema", "-root", repoRoot}, &stdout, &stderr); rc != 0 {
		t.Fatalf("Expected rc 0, found %d: %s", rc, stderr.String())
	}

	committed, err := os.ReadFile(filepath.Join(repoRoot, "schema", "config.json"))
	if err != nil {
		t.Fatal(err)
	}

	if !bytes.Equal(committed, stdout.Bytes()) {
		t.Error("schema/config.json is out of date. Run: go run ./tools/schema -o schema/config.json")
	}
}

func TestNames(t *testing.T) {
	names, err := Names(repoRoot)
	if err != nil {
		t.Fatal(err)
	}

	found := map[string]bool{}

	for _, n := range names {
		found[n] = true
	}

	for _, n := range []string{"GBT_CARS", "GBT_CAR_DIR_DEPTH", "GBT_CAR_CUSTOM_TEXT_CMD", "GBT_CAR_CUSTOM_DISPLAY_EXECUTOR_PARAM", "GBT_CAR_EXECTIME_BELL"} {
		if !found[n] {
			t.Errorf("Expected %s in the names.", n)
		}
	}

	for _, n := range []string{"GBT_CONFIG", "GBT_CAR", "GBT_CAR_EXECTIME_SECS", "GBT__HOME"} {
		if found[n] {
			t.Errorf("Expected %s not to be in the names.", n)
		}
	}

	if _, err := Names(t.TempDir()); err == nil {
		t.Error("Expected an error for a directory without sources.")
	}
}

func TestDocs(t *testing.T) {
	readme := "- `GBT_A='x'`\n\n  First line\n  second line.\n\n  Other paragraph.\n\n" +
		"- `GBT_B`\n\n  ```shell\n  code\n  ```\n\n- `GBT_C='{{ X }}'`\n\n  Text.\n"

	docs := Docs([]byte(readme))

	expected := map[string]doc{
		"GBT_A": {Default: "x", Description: "First line second line."},
		"GBT_B": {Default: "", Description: ""},
		"GBT_C": {Default: "{{ X }}", Description: "Text."},
	}

	for name, d := range expected {
		if docs[name] != d {
			t.Errorf("Expected %s to be %+v, found %+v.", name, d, docs[name])
		}
	}
}

func TestGenerate(t *testing.T) {
	names := []string{
		"GBT_CARS",
		"GBT_FORCE_HIGHER_COLORS",
		"GBT_CAR_DIR_DEPTH",
		"GBT_CAR_DIR_SEP",
		"GBT_CAR_DIR_SEP_BG",
		"GBT_CAR_DIR_SEP_TEXT",
		"GBT_CAR_CUSTOM_TEXT_CMD",
	}
	docs := map[string]doc{
		"GBT_CAR_DIR_DEPTH":    {Default: "1", Description: "Depth."},
		"GBT_CAR_DIR_SEP_TEXT": {Description: "Separator."},
	}

	data, err := Generate(names, docs)
	if err != nil {
		t.Fatal(err)
	}

	var s map[string]any

	if err := json.Unmarshal(data, &s); err != nil {
		t.Fatal(err)
	}

	get := func(v any, path ...string) any {
		for _, p := range path {
			v = v.(map[string]any)[p]
		}

		return v
	}

	if d := get(s, "properties", "car", "properties", "dir", "properties", "depth", "description"); d != "Depth. Default: `1` (GBT_CAR_DIR_DEPTH)" {
		t.Errorf("Unexpected description of depth: %v", d)
	}

	sep := get(s, "properties", "car", "properties", "dir", "properties", "sep").(map[string]any)

	if sep["description"] != "Separator. (GBT_CAR_DIR_SEP)" || len(sep["anyOf"].([]any)) != 2 {
		t.Errorf("Unexpected schema of sep: %v", sep)
	}

	if get(s, "properties", "force_higher_colors", "$ref") != "#/$defs/bool" {
		t.Error("Expected force_higher_colors to be a single boolean key.")
	}

	custom := get(s, "properties", "car", "patternProperties", "^custom[A-Za-z0-9]*$", "properties", "text", "properties", "cmd")
	if custom == nil {
		t.Error("Expected the custom car to have text.cmd.")
	}

	if _, err := Generate([]string{"GBT_CARS"}, nil); err == nil {
		t.Error("Expected an error without car settings.")
	}
}

func TestRun(t *testing.T) {
	var stdout, stderr bytes.Buffer

	out := filepath.Join(t.TempDir(), "schema.json")

	if rc := run([]string{"schema", "-root", repoRoot, "-o", out}, &stdout, &stderr); rc != 0 {
		t.Fatalf("Expected rc 0, found %d: %s", rc, stderr.String())
	}

	if data, err := os.ReadFile(out); err != nil || !strings.Contains(string(data), "GBT_CAR_DIR_DEPTH") {
		t.Errorf("Expected the schema in the output file, found error %v.", err)
	}

	if rc := run([]string{"schema", "-unknown"}, &stdout, &stderr); rc != 2 {
		t.Errorf("Expected rc 2 for an unknown flag, found %d.", rc)
	}

	if rc := run([]string{"schema", "-root", t.TempDir()}, &stdout, &stderr); rc != 1 {
		t.Errorf("Expected rc 1 for a directory without sources, found %d.", rc)
	}

	if rc := run([]string{"schema", "-root", repoRoot, "-o", t.TempDir()}, &stdout, &stderr); rc != 1 {
		t.Errorf("Expected rc 1 when the output can't be written, found %d.", rc)
	}
}
