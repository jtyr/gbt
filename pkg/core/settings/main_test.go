package settings

import (
	"testing"
)

func TestIsTrue(t *testing.T) {
	for _, v := range []string{"true", "True", "TRUE", "yes", "Yes", "YES", "1"} {
		if !IsTrue(v) {
			t.Errorf("Expected '%s' to be true.", v)
		}
	}

	for _, v := range []string{"", "No", "0", "false", "on"} {
		if IsTrue(v) {
			t.Errorf("Expected '%s' to be false.", v)
		}
	}
}

func TestLookupOrder(t *testing.T) {
	s := New(
		MapLookup(map[string]string{"A": "first"}),
		MapLookup(map[string]string{"A": "second", "B": "second", "E": ""}),
	)

	tests := []struct {
		key   string
		val   string
		found bool
	}{
		{key: "A", val: "first", found: true},
		{key: "B", val: "second", found: true},
		{key: "E", val: "", found: true},
		{key: "C", val: "", found: false},
	}

	for _, test := range tests {
		val, found := s.Lookup(test.key)

		if val != test.val || found != test.found {
			t.Errorf("%s: Expected ('%s', %t), found ('%s', %t).", test.key, test.val, test.found, val, found)
		}
	}
}

func TestNilReadsEnv(t *testing.T) {
	t.Setenv("GBT_TEST_SETTING", "env")

	var s *Settings

	if val := s.Get("GBT_TEST_SETTING", "fallback"); val != "env" {
		t.Errorf("Expected 'env', found '%s'.", val)
	}

	if val := FromEnv().Get("GBT_TEST_SETTING", "fallback"); val != "env" {
		t.Errorf("Expected 'env', found '%s'.", val)
	}
}

func TestGet(t *testing.T) {
	s := FromMap(map[string]string{"SET": "test", "EMPTY": ""})

	tests := []struct {
		key      string
		fallback string
		expected string
	}{
		{key: "SET", fallback: "x", expected: "test"},
		{key: "EMPTY", fallback: "x", expected: ""},
		{key: "UNSET", fallback: "x", expected: "x"},
	}

	for _, test := range tests {
		if val := s.Get(test.key, test.fallback); val != test.expected {
			t.Errorf("%s: Expected '%s', found '%s'.", test.key, test.expected, val)
		}
	}
}

func TestGetBool(t *testing.T) {
	s := FromMap(map[string]string{"YES": "yes", "NO": "0", "EMPTY": ""})

	tests := []struct {
		key      string
		fallback bool
		expected bool
	}{
		{key: "YES", fallback: false, expected: true},
		{key: "NO", fallback: true, expected: false},
		{key: "EMPTY", fallback: true, expected: false},
		{key: "UNSET", fallback: true, expected: true},
		{key: "UNSET", fallback: false, expected: false},
	}

	for _, test := range tests {
		if val := s.GetBool(test.key, test.fallback); val != test.expected {
			t.Errorf("%s: Expected %t, found %t.", test.key, test.expected, val)
		}
	}
}

func TestGetInt(t *testing.T) {
	s := FromMap(map[string]string{"INT": "5", "BAD": "x"})

	tests := []struct {
		key      string
		fallback int
		expected int
	}{
		{key: "INT", fallback: 1, expected: 5},
		{key: "BAD", fallback: 1, expected: 1},
		{key: "UNSET", fallback: 1, expected: 1},
	}

	for _, test := range tests {
		if val := s.GetInt(test.key, test.fallback); val != test.expected {
			t.Errorf("%s: Expected %d, found %d.", test.key, test.expected, val)
		}
	}
}

func TestGetFloat(t *testing.T) {
	s := FromMap(map[string]string{"FLOAT": "2.5", "BAD": "x"})

	tests := []struct {
		key      string
		fallback float64
		expected float64
	}{
		{key: "FLOAT", fallback: 1, expected: 2.5},
		{key: "BAD", fallback: 1, expected: 1},
		{key: "UNSET", fallback: 1, expected: 1},
	}

	for _, test := range tests {
		if val := s.GetFloat(test.key, test.fallback); val != test.expected {
			t.Errorf("%s: Expected %f, found %f.", test.key, test.expected, val)
		}
	}
}
