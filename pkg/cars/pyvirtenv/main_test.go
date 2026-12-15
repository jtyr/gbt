package pyvirtenv

import (
	"testing"

	"github.com/jtyr/gbt/pkg/core/settings"
)

func TestInit(t *testing.T) {
	tests := []struct {
		virtenv         string
		expectedDisplay bool
	}{
		{
			virtenv:         "",
			expectedDisplay: false,
		},
		{
			virtenv:         "test",
			expectedDisplay: true,
		},
	}

	for i, test := range tests {
		car := Car{}
		car.SetSettings(settings.FromMap(map[string]string{"VIRTUAL_ENV": test.virtenv}))

		car.Init()

		if car.Display != test.expectedDisplay {
			t.Errorf("Test [%d]: Expected %t, found %t.", i, test.expectedDisplay, car.Display)
		}
	}
}

func TestTexts(t *testing.T) {
	car := Car{}
	car.SetSettings(settings.FromMap(map[string]string{
		"VIRTUAL_ENV":                 "/path/to/myenv",
		"GBT_CAR_PYVIRTENV_ICON_TEXT": "icon",
	}))

	car.Init()

	if text := car.Model["Icon"].Text; text != "icon" {
		t.Errorf("Expected icon text 'icon', found '%s'.", text)
	}

	if text := car.Model["Name"].Text; text != "myenv" {
		t.Errorf("Expected name text 'myenv', found '%s'.", text)
	}
}
