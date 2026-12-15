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
