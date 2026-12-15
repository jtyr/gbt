package utils

import (
	"fmt"
	"testing"
)

func getTestPrefix(testN int) string {
	return fmt.Sprintf("Test [%d]: ", testN)
}

func TestRun(t *testing.T) {
	tests := []struct {
		cmd    []string
		trim   bool
		rc     int
		stdout string
		stderr string
	}{
		{cmd: []string{"find", "/", "-maxdepth", "1", "-name", "tmp"}, trim: true, rc: 0, stdout: "/tmp", stderr: ""},
		{cmd: []string{"sh", "-c", "echo ' out '; echo ' err ' >&2; exit 7"}, trim: true, rc: 7, stdout: "out", stderr: "err"},
		{cmd: []string{"sh", "-c", "echo ' out '; echo ' err ' >&2; exit 7"}, trim: false, rc: 7, stdout: " out \n", stderr: " err \n"},
		{cmd: []string{"unknown_command"}, trim: false, rc: 1, stdout: "", stderr: "exec: \"unknown_command\": executable file not found in $PATH"},
	}

	for i, test := range tests {
		testPrefix := getTestPrefix(i)
		rc, stdout, stderr := Run(test.cmd, test.trim)

		if test.rc != rc || test.stdout != stdout || test.stderr != stderr {
			t.Errorf(
				"%sExpected (RC='%d'; STDOUT='%s'; STDERR='%s'), found (RC='%d'; STDOUT='%s'; STDERR='%s').",
				testPrefix,
				test.rc,
				test.stdout,
				test.stderr,
				rc,
				stdout,
				stderr)
		}
	}
}
