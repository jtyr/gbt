// Package utils provides helpers for running commands.
package utils

import (
	"bytes"
	"os/exec"
	"strings"
	"syscall"
)

const defaultFailedCode = 1

// Run runs a command and returns the exit code, stdout and stderr output.
func Run(args []string, params ...bool) (rc int, stdout string, stderr string) {
	trim := len(params) == 0 || params[0]

	var outbuf, errbuf bytes.Buffer
	cmd := exec.Command(args[0], args[1:]...)
	cmd.Stdout = &outbuf
	cmd.Stderr = &errbuf

	err := cmd.Run()
	stdout = outbuf.String()
	stderr = errbuf.String()

	if err != nil {
		if exitError, ok := err.(*exec.ExitError); ok {
			ws := exitError.Sys().(syscall.WaitStatus)
			rc = ws.ExitStatus()
		} else {
			rc = defaultFailedCode

			if stderr == "" {
				stderr = err.Error()
			}
		}
	} else {
		ws := cmd.ProcessState.Sys().(syscall.WaitStatus)
		rc = ws.ExitStatus()
	}

	if trim {
		stdout = strings.TrimSpace(stdout)
		stderr = strings.TrimSpace(stderr)
	}

	return
}
