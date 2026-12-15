package main

import (
	"bytes"
	"go/parser"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

const repoRoot = "../.."

func TestModelsUpToDate(t *testing.T) {
	var stdout, stderr bytes.Buffer

	if rc := run([]string{"psmodel", "-root", repoRoot}, &stdout, &stderr); rc != 0 {
		t.Fatalf("Expected rc 0, found %d: %s", rc, stderr.String())
	}

	committed, err := os.ReadFile(filepath.Join(repoRoot, "sources", "gbts", "car", "_models.ps1"))
	if err != nil {
		t.Fatal(err)
	}

	if !bytes.Equal(committed, stdout.Bytes()) {
		t.Error("sources/gbts/car/_models.ps1 is out of date. Run: go run ./tools/psmodel -o sources/gbts/car/_models.ps1")
	}
}

func TestRun(t *testing.T) {
	var stdout, stderr bytes.Buffer

	if rc := run([]string{"psmodel", "-unknown"}, &stdout, &stderr); rc != 2 {
		t.Errorf("Expected rc 2 for an unknown flag, found %d", rc)
	}

	if rc := run([]string{"psmodel", "-root", t.TempDir()}, &stdout, &stderr); rc != 1 {
		t.Errorf("Expected rc 1 for a missing root, found %d", rc)
	}

	out := filepath.Join(t.TempDir(), "models.ps1")

	if rc := run([]string{"psmodel", "-root", repoRoot, "-o", out}, &stdout, &stderr); rc != 0 {
		t.Fatalf("Expected rc 0, found %d: %s", rc, stderr.String())
	}

	if rc := run([]string{"psmodel", "-root", repoRoot, "-o", filepath.Join(out, "x")}, &stdout, &stderr); rc != 1 {
		t.Errorf("Expected rc 1 for an unwritable output, found %d", rc)
	}
}

func TestPsString(t *testing.T) {
	tests := map[string]string{
		"":     "''",
		"a":    "'a'",
		"it's": "'it''s'",
		"":    "('' + [char]0xE0B0)",
		"aµ":   "('' + 'a' + [char]0xB5)",
	}

	for in, expected := range tests {
		if found := psString(in); found != expected {
			t.Errorf("psString(%q): expected %s, found %s", in, expected, found)
		}
	}
}

func TestExprErrors(t *testing.T) {
	for _, src := range []string{"a[0]", "f(x)", "fmt.Sprintf(\"%d\", 1)", "x.y.z()"} {
		e, err := parser.ParseExpr(src)
		if err != nil {
			t.Fatal(err)
		}

		if found, err := expr(e); err == nil {
			t.Errorf("expr(%s): expected an error, found %s", src, found)
		}
	}
}

func TestGenerateContainsAllCars(t *testing.T) {
	data, err := Generate(repoRoot)
	if err != nil {
		t.Fatal(err)
	}

	for _, name := range []string{"Aws", "Azure", "Custom", "Dir", "Exectime", "Gcp", "Git", "Hostname", "Kubectl", "Os", "Pyvirtenv", "Sign", "Status", "Time"} {
		if !strings.Contains(string(data), "function GbtModel"+name+" {") {
			t.Errorf("Model of the %s car not found", name)
		}
	}
}
