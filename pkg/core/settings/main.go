// Package settings provides access to the GBT settings, such as GBT_CARS or
// GBT_CAR_DIR_BG, which can come from several sources (e.g. env vars).
package settings

import (
	"os"
	"strconv"
)

// Lookup returns the value of the setting and whether it was found.
type Lookup func(key string) (string, bool)

// Settings looks up settings in a list of sources. The first source which
// has the setting wins. A nil Settings reads from the environment.
type Settings struct {
	lookups []Lookup
}

// New returns Settings reading from the lookups in the given order.
func New(lookups ...Lookup) *Settings {
	return &Settings{lookups: lookups}
}

// FromEnv returns Settings reading from the environment.
func FromEnv() *Settings {
	return New(os.LookupEnv)
}

// FromMap returns Settings reading from the map. It's useful for tests.
func FromMap(m map[string]string) *Settings {
	return New(MapLookup(m))
}

// MapLookup returns a Lookup reading from the map.
func MapLookup(m map[string]string) Lookup {
	return func(key string) (string, bool) {
		val, ok := m[key]

		return val, ok
	}
}

// Lookup returns the value of the setting and whether it was found.
func (s *Settings) Lookup(key string) (string, bool) {
	if s == nil {
		return os.LookupEnv(key)
	}

	for _, l := range s.lookups {
		if val, ok := l(key); ok {
			return val, true
		}
	}

	return "", false
}

// Get returns the value of the setting or the fallback if it's not set.
func (s *Settings) Get(key, fallback string) string {
	if val, ok := s.Lookup(key); ok {
		return val
	}

	return fallback
}

// GetBool is the same like Get but for boolean values.
func (s *Settings) GetBool(key string, fallback bool) bool {
	if val, ok := s.Lookup(key); ok {
		return IsTrue(val)
	}

	return fallback
}

// GetInt is the same like Get but for integer values. The fallback is
// returned also if the value isn't a valid integer.
func (s *Settings) GetInt(key string, fallback int) int {
	if val, ok := s.Lookup(key); ok {
		if i, err := strconv.Atoi(val); err == nil {
			return i
		}
	}

	return fallback
}

// GetFloat is the same like Get but for float values. The fallback is
// returned also if the value isn't a valid float.
func (s *Settings) GetFloat(key string, fallback float64) float64 {
	if val, ok := s.Lookup(key); ok {
		if f, err := strconv.ParseFloat(val, 64); err == nil {
			return f
		}
	}

	return fallback
}

// IsTrue returns true if the value is one of the strings meaning true.
func IsTrue(value string) bool {
	switch value {
	case "true", "True", "TRUE", "yes", "Yes", "YES", "1":
		return true
	}

	return false
}
