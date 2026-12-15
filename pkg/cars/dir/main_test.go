package dir

import (
	"os"
	"os/user"
	"testing"

	"github.com/jtyr/gbt/pkg/core/settings"
)

func TestInit(t *testing.T) {
	usr, err := user.Current()
	if err != nil {
		t.Fatal(err)
	}

	home := usr.HomeDir

	tests := []struct {
		pwd            string
		expectedOutput string
		sep            string
		depth          string
		nonCurLen      string
	}{
		{
			pwd:            "/",
			expectedOutput: "/",
		},
		{
			pwd:            "/bin",
			expectedOutput: "bin",
		},
		{
			pwd:            "C:\\",
			expectedOutput: "C:",
			sep:            "\\",
		},
		{
			pwd:            "C:\\tmp",
			expectedOutput: "tmp",
			sep:            "\\",
		},
		{
			pwd:            "//",
			expectedOutput: "//",
		},
		{
			pwd:            home,
			expectedOutput: "~",
		},
		{
			pwd:            "/usr",
			expectedOutput: "",
			depth:          "0",
		},
		{
			pwd:            "/usr",
			expectedOutput: "/usr",
			depth:          "999",
		},
		{
			pwd:            "C:\\Windows\\system32",
			expectedOutput: "C:\\Windows\\system32",
			sep:            "\\",
			depth:          "999",
		},
		{
			pwd:            "/usr/share/ssl",
			expectedOutput: "share/ssl",
			depth:          "2",
		},
		{
			pwd:            "/usr/share/ssl",
			expectedOutput: "s/ssl",
			depth:          "2",
			nonCurLen:      "1",
		},
		{
			pwd:            "C:\\Windows\\system32",
			expectedOutput: "W\\system32",
			sep:            "\\",
			depth:          "2",
			nonCurLen:      "1",
		},
		{
			pwd:            "C:\\Windows\\system32",
			expectedOutput: "C:\\W\\system32",
			sep:            "\\",
			depth:          "999",
			nonCurLen:      "1",
		},
		{
			pwd:            "/a/bb/ccc",
			expectedOutput: "a/bb/ccc",
			depth:          "3",
			nonCurLen:      "2",
		},
		{
			pwd:            "/žluť/kůň",
			expectedOutput: "ž/kůň",
			depth:          "2",
			nonCurLen:      "1",
		},
	}

	for i, test := range tests {
		s := map[string]string{"PWD": test.pwd}

		if test.depth != "" {
			s["GBT_CAR_DIR_DEPTH"] = test.depth
		}

		if test.nonCurLen != "" {
			s["GBT_CAR_DIR_NONCURLEN"] = test.nonCurLen
		}

		car := Car{}
		car.SetSettings(settings.FromMap(s))

		if test.sep != "" {
			osSep = test.sep
		} else {
			osSep = string(os.PathSeparator)
		}

		car.Init()

		if car.Model["Dir"].Text != test.expectedOutput {
			t.Errorf("Test [%d]: Expected '%s', found '%s'.", i, test.expectedOutput, car.Model["Dir"].Text)
		}
	}
}
