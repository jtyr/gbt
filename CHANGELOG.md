Changelog
=========

All notable changes to this project are documented in this file. The format
is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the
project adheres to [Semantic Versioning](https://semver.org/).

[Unreleased]
------------

[2.1.0]
-------

### Added

- [Config file](README.md#config-file) in YAML format (`~/.config/gbt/config.yaml`
  or `GBT_CONFIG`) with [JSON Schema](schema/config.json) to configure GBT on
  top of the environment variables. The settings can be exported for the shell
  with `gbt -export bash|zsh|sh|pwsh`.
- PowerShell implementation of GBT (`sources/gbts/gbts.ps1`) producing the same
  prompt like the binary, and the prompt forwarding from PowerShell
  (`sources/gbts/cmd/local.ps1`).
- `GBT_SHELL='pwsh'` and `GBT_SHELL='powershell'`.
- `Aws`, `Azure` and `Gcp` cars.
- Support for Windows (PowerShell) including the Windows paths in the `Dir` car.
- True colors (`GBT_CAR_*_BG='255;0;0'`) and `GBT_FORCE_HIGHER_COLORS`.
- `strikeout` formatting.
- Colors and formatting of the car separators (`GBT_SEPARATOR_BG/FG/FM` and
  `GBT_CAR_*_SEP_BG/FG/FM`).
- `Duration` and `Seconds` elements of the `ExecTime` car.
- `GBT_CAR_DIR_NONCURLEN` to shorten the names of the non-current directories.
- Executor of the commands of the `Custom` cars (`GBT_CAR_CUSTOM_EXECUTOR` and
  `GBT_CAR_CUSTOM_EXECUTOR_PARAM`).
- Prompt forwarding for `gssh` (`gcloud compute ssh`) and `kubectl` and
  automatic aliases of the forwarding plugins.
- `GBT__GSSH_ALIAS` to rename the `gssh` alias.
- `mrdrup` theme of the prompt forwarding.
- Packages for Homebrew (cask), Chocolatey and AUR built by the release
  pipeline, and signed DEB and RPM packages in the GitHub releases.

### Changed

- The `Kubectl` car is displayed only if the current context is set and it
  shows the namespace only within the current context.
- The AWS and Azure icons use the codes available in Nerd Fonts v2.2+ and v3.
- The Bash implementation (GBTS) produces the same prompt like the binary and
  works with the BSD tools (macOS).
- Go 1.26 is required to build GBT.

### Fixed

- Formatting of the root element of the cars.
- Truncation of the multibyte directory names in the `Dir` car.
- `GBT_CAR_AWS_PROFILE_*` and `GBT_CAR_AWS_REGION_*` variables of the `Aws` car.
- `GBT_CAR_PYVIRTENV_ICON_TEXT` of the `PyVirtEnv` car.
- `GBT_CAR_CUSTOM*_DISPLAY_EXECUTOR_PARAM` of the `Custom` car.
- Copying of the config file into the pod by the `kubectl` forwarding.

### Removed

- Packagecloud repositories of the DEB and RPM packages. The packages are
  available in the GitHub releases.

[2.0.0]
-------

See the [GitHub release](https://github.com/jtyr/gbt/releases/tag/v2.0.0) and
the [releases](https://github.com/jtyr/gbt/releases) before.

[Unreleased]: https://github.com/jtyr/gbt/compare/v2.1.0...HEAD
[2.1.0]: https://github.com/jtyr/gbt/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/jtyr/gbt/releases/tag/v2.0.0
