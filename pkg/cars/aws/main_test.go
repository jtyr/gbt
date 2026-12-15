package aws

import (
	"os"
	"os/user"
	"path/filepath"
	"testing"

	"github.com/jtyr/gbt/pkg/core/settings"
)

func TestInit(t *testing.T) {
	tests := []struct {
		configContent   string
		profileName     string
		expectedProfile string
		expectedRegion  string
	}{
		{
			configContent:   "[default]\nregion = eu-west-2\n",
			profileName:     "",
			expectedProfile: "default",
			expectedRegion:  "eu-west-2",
		},
		{
			configContent:   "[default]\nregion = eu-west-2\n[profile test]\nregion = eu-west-2\n",
			profileName:     "test",
			expectedProfile: "test",
			expectedRegion:  "eu-west-2",
		},
		{
			configContent:   "[default]\nregion = eu-west-2\n[profile test]\noutput = json\n",
			profileName:     "test",
			expectedProfile: "test",
			expectedRegion:  "",
		},
	}

	for i, test := range tests {
		tmpHomeDir := ""

		// Write config
		if test.configContent != "" {
			tmpDir := t.TempDir()
			tmpHomeDir = tmpDir

			err := os.MkdirAll(filepath.Join(tmpDir, ".aws"), 0755)
			if err != nil {
				t.Errorf("failed to create temp dir: %s", err)
			}

			config := filepath.Join(tmpDir, ".aws", "config")
			if err := os.WriteFile(config, []byte(test.configContent), 0644); err != nil {
				t.Errorf("failed to write config file: %s", err)
			}
		}

		usr = &user.User{
			HomeDir: tmpHomeDir,
		}

		s := map[string]string{}

		if test.profileName != "" {
			s["AWS_PROFILE"] = test.profileName
		}

		car := Car{}
		car.SetSettings(settings.FromMap(s))
		car.Init()

		if car.Model["Profile"].Text != test.expectedProfile {
			t.Errorf("Test [%d]: Expected Profile '%s', found '%s'.", i, test.expectedProfile, car.Model["Profile"].Text)
		}

		if car.Model["Region"].Text != test.expectedRegion {
			t.Errorf("Test [%d]: Expected Region '%s', found '%s'.", i, test.expectedRegion, car.Model["Region"].Text)
		}
	}
}
