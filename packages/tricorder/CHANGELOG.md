# Changelog

All notable changes to `tricorder` will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to the [PVP](https://pvp.haskell.org/).

## [Unreleased]

### Changed

- The daemon is now started as a separate process instead of forked off from
  the running CLI process.

### Fixed

- The build session now honors `session.build.ghci` startup and shutdown
  timeouts and extra setup commands. This is a non-breaking fix. (Thanks @michael-xavier-well)
- On MacOS, `tricorder ui` and other commands that start the daemon no longer
  fail with "Lost contact with the daemon" unless
  `OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES` is set. The daemon is now started by
  re-executing `tricorder` (as the internal `daemon run` command) instead of
  forking it.

## [1.1.1.0] - 2026-11-23

### Changed

- The statically linked binaries (GitHub release artifacts and the
  `tricorder-static` Nix package) now bundle terminfo entries for common
  terminals (xterm, screen, tmux, linux, alacritty, foot, wezterm), so the TUI
  starts on hosts without a terminfo database.
- The standalone Tricorder daemon `tricorder-daemon` now properly writes its
  output to `stderr` instead to a file when started directly instead of as a
  daemonized process from Tricorder's CLI. This simplifies debugging daemon
  issues by properly exposing the error output from the daemon.
- `tricorder-daemon`, the optional standalone daemon binary for Tricorder, is
  now statically built and included in GitHub releases.
- Bumped `atelier-core` requirement to `==1.2.*`.
- Bumped `tricorder-types` requirement to `==1.2.*`.

## [1.1.0.0] - 2026-11-18

### Changed

- Tricorder will now look upwards in the directory tree for recognized Cabal or
  Stack files to find the root of the project to build. So if you run
  `tricorder ui` from a subdirectory in your repo, Tricorder will walk upwards
  to the root of your repo (or to the root of the package you're in, if you are
  in one package of a multi-package repo), and use that as the root of the
  project. Defaults to the current working directory (the old behavior) if no
  Cabal or Stack files are found.
- When the project root is a package inside a larger project, Tricorder now
  also looks in ancestor directories for `stack.yaml` (to decide whether to use
  Stack, and to reload when it changes) and `cabal.project` (to decide whether
  to use multi-repl), as `stack` and `cabal` do. Tricorder still only works on
  the package it was started in.
- Changes to `cabal.project.local` and `cabal.project.freeze` now trigger a
  reload, and `~/.config/cabal/config` is now consulted in addition to
  `~/.cabal/config`.
- Failed hooks now output a message to the log file.
- `tricorder daemon info` now outputs the full session instead of just the
  build targets and watch directories.
- Moved Tricorder's default log file location from `XDG_RUNTIME_DIR` to
  `XDG_CACHE_HOME`. This is more sensible for users, since `XDG_RUNTIME_DIR`
  can sometimes be mounted as a `tmpfs` system, meaning Tricorder is filling up
  developers' RAM unnecessarily.
- Tricorder will now truncate the log file on daemon startup, if it exists. To
  prevent this from happening, set the environment variable
  `TRICORDER_NO_LOG_TRUNCATE=1`.
- Atomic writes, which is the default for many editors like Neovim and Emacs,
  no longer trigger the `haskell.file_added` hook instead of the
  `haskell.file_modified` hook. This was caused by how atomic writes work: when
  a file is modified in Neovim or Emacs or any editor using atomic writing,
  they first save the file with the changed content in a separate location,
  remove the existing, old version of the file, and move the file with the
  changes from the temporary location into the location of the old one. To
  Tricorder, this looked like you first removed the existing file, and then
  re-added it, which was debounced and merged into a single "added" event. Now
  a "remove" immediately followed by an "added" is considered a "modified"
  event. Granted, there are some edge-cases here where there might be
  legitimate "remove, added" events in the same debounce window for a single
  file that should be treated as separate calls to `haskell.file_removed` and
  `haskell.file_added` hooks, but we'll leave this for later.
- Object keys from `tricorder status --json` are now formatted in `quiet_snake`
  casing.

### Fixed

- A `stack.yaml` without a `packages` key no longer fails to parse. Like Stack,
  Tricorder now defaults `packages` to `["."]`.
- `Shift + R` in `tricorder ui` raised an error about
  `Invalid argument 'restart'`. It used the now-removed `tricorder restart`
  command to restart the daemon, but has now been fixed.
- Errors would sometimes linger on even though the source of the error was
  fixed or changed. This was especially prevalent when moving existing data
  types imported from other modules into a new module. Even though you would
  fix the references to that data type in the importing modules, Tricorder
  would complain that they attempt to import the data type from the old module.
  This has now been fixed.
- Fixed Haskell file hooks not triggering.
- Fixed reported compilation errors hanging around after you've fixed them.

## [1.0.0.0] - 2026-10-29

### Added

- Flag `--use-current` to force Tricorder to _not_ wait for the current build,
  and use the incomplete build when reporting the status. This is the inverse
  of the previous `--wait` flag.
- Flag `--prevent-daemon` to prevent Tricorder from starting the daemon if it
  is not already running. This is the inverse of the previous `--start-daemon`
  flag.
- Flag `--help-json` for `tricorder test suites`, which prints the JSON Schema
  (draft 2020-12) of the output of `tricorder test suites --json`.

### Changed

- Moved config option `session.test_timeout` to `session.test.timeout_ms`.
- Moved config option `session.test_memory_limit` to `session.test.memory_limit`.
- Renamed flag `--force` to `--ignore-pending-queries`.

### Removed

- Removed deprecated config option `session.command`.
- Removed deprecated config option `session.targets`.
- Removed deprecated config option `session.test_targets`.
- Removed deprecated subcommand `test-results`.
- Removed deprecated subcommand `start`.
- Removed deprecated subcommand `stop`.
- Removed deprecated subcommand `restart`.
- Removed flag `--wait`. Tricorder now waits for the current build to finish by
  default. Use `--use-current` to keep the old default behavior.
- Removed flag `--start-daemon`. Tricorder now starts the daemon by default.
  Use `--prevent-daemon` to keep the old default behavior.

## [0.7.0.0] - 2026-10-23

### Added

- Option to configure how long Tricorder will wait for GHCi to start up and
  shut down.
- Option to set initial commands to pass to GHCi on startup.

### Changed

- `tricorder status` without `--verbose` now shows only the first line of a
  test suite's error message, unless `--verbose` is set.
  Previously, a test suite that failed on startup printed
  the whole cabal/GHCi log on every `status` call.
  ([#585](https://github.com/tweag/tricorder/issues/585)) (Thanks @RyosukeDTomita!)
- The following commands have been moved, and are invoked under a different name:
  - `tricorder start`: `tricorder daemon start`
  - `tricorder stop`: `tricorder daemon stop`
  - `tricorder restart`: `tricorder daemon restart`
    They otherwise function identically to before.
- The following commands `tricorder status` and `tricorder eval-comments` now
  support the `--start-daemon` flag to automatically start the daemon if it is
  not already running. This will become the default behavior for all
  subcommands in the next `MAJOR.MAJOR` release.

### Deprecated

- `tricorder start`: use `tricorder daemon start` instead.
- `tricorder stop`: use `tricorder daemon stop` instead.
- `tricorder restart`: use `tricorder daemon restart` instead.

## [0.6.0.0] - 2026-10-20

### Added

- `tricorder test suites [TEST-TARGET...]` shows test suites, their test cases
  and their output. `--fields` picks what to show for each suite, e.g.
  `--fields 'name,cases(description,failure)'`; by default it shows a summary
  of each suite. `--failed-only` keeps only failed suites and their failed test
  cases. Text output is YAML, and `--json` gives JSON. This will replace
  `tricorder test-results`. Non-breaking.
- `tricorder source MODULE#SYMBOL` now follows re-exports: a symbol that
  `MODULE` re-exports rather than defines (e.g. `Data.Text#pack`, defined in
  `Data.Text.Internal`) is traced to its defining module, and its source is
  printed under a `-- Re-exported from <module>` line.
- `tricorder source` now takes optional `--max-depth N` (re-export hops to
  follow, default 5; `0` disables following) and `--max-modules N` (modules to
  read while following, default 24) to bound the re-export search.
- `tricorder source` now finds modules defined in the project itself, searching
  the `hs-source-dirs` of every component of every project package before
  falling back to installed packages.

### Changed

- Navigation in `tricorder ui` is now done with the left and right arrow keys
  (or `h` and `l`), where you switch to the left or right tab accordingly. The
  previous hotkey-based solution where you had to know which key related to
  which tab felt antiquated, and less intuitive compared to just moving between
  them left and right. You will get errors when starting Tricorder with old,
  unsupported key bindings in your `keybindings` config. These take the following form:

  ```
  Error(s) encountered when attempting to parse key bindings:
  Unrecognized key event: foo_bar
  ```

- Default key binding for the "help" view is now `?`. This key binding is
  supported as expected on keyboards where `?` is inputted with a modifier key.
- Configuration parsing issues are now properly surfaced to the user, and shown
  in `tricorder ui`, as well as being outputted to `stderr` for other commands.

### Fixed

- When the build command exits before GHCi starts, its output is now shown as
  plain text in `tricorder ui`, `tricorder status` and the JSON output.
  Previously it was rendered with `show`, so it appeared as
  `StartupFailed "..."` with line breaks printed as a literal `\n`.
  ([#542](https://github.com/tweag/tricorder/issues/542)) (Thanks @RyosukeDTomita)
- Pre-built binaries on GitHub were built against paths in `/nix/store`, and
  were not portable to systems that did not have Nix installed. The binaries
  are now correctly linked to be used on non-Nix machines, and NixOS machines
  with `nix-ld` enabled.
- Tricorder would sometimes not react to `.cabal` file changes, especially when
  there were existing build failures. This should now be fixed by reverting
  parts of an earlier change where the daemon's build state logic.
- Tricorder would sometimes keep old diagnostic messages from previous build
  failures around when files were moved. This would cause said diagnostic
  failures to persist until the daemon was manually restarted either through
  `tricorder restart`, or using `Shift+R` in `tricorder ui`. This was caused by
  handling the builder state in a layer above the builder restart logic,
  causing the builder state to persist between builder restarts (which happen
  when the `.cabal` file changes, like when adding or removing modules). This
  should now be fixed.

### Deprecated

- `tricorder test-results`: to be replaced by `tricorder test suites`.

## [0.5.0.0] - 2026-10-02

### Added

- Log test suite commands.
- `session.build`, `session.test`, and `session.eval` config sections, each
  independently configuring the command used to build the project, run test
  suites, and evaluate eval comments. See
  [Configuring Tricorder] for a complete,
  up-to-date description of these options.
- `tricorder daemon info` subcommand showing daemon info. This information was
  moved from `tricorder ui`.
- Tricorder now supports running tests with regular `cabal test` or
  `stack test`. Tricorder will automatically detect whether the tests are ran
  in GHCi or through a regular `cabal/stack test` by inspecting the configured
  `session.test.command_template`. You can force the output mode to use by
  setting `session.test.output_mode`. See [Configuring Tricorder] for more
  information.

### Changed

- Deprecate configuration options `session.command`, `session.targets` and
  `session.test_targets` in favor of `session.build.command_template`,
  `session.build.targets` and `session.test.targets`, respectively.
- Tricorder now uses `brick` `3.0` for its TUI.

### Fixed

- Multi-package Stack projects were being resolved as single-package Stack
  projects. (Thanks @marcosh!)
- When Tricorder detects that the project is a Stack project, it now correctly
  inspects `stack.yaml` for packages instead of assuming packages are listed in
  `cabal.project`.

### Removed

- `tricorder ui` no longer has the "Daemon info" tab. This tab contains
  information that is rarely necessary to have as accessible as in the TUI, so it
  has been moved to a separate `tricorder daemon info` subcommand.

## [0.4.1.1] - 2026-09-21

### Fixed

- Output from eval comments no longer runs outside of the terminal, and instead
  wraps around.
- Component marked as `buildable: False` are not omitted from Tricorder's list
  of targets.
- GHC plugins declared via `-fplugin` are no longer silently skipped on reload
  on GHC 9.14, causing a flood of spurious diagnostics.
- Frequent wakeups while idle caused Tricorder to run GC unnecessarily. The
  length of time between idle checks has now been increased. (Thanks @agentm!)
- Errors and issues that occur when reading from GHCi will now be logged. To
  capture specific parts of the GHCi output, Tricorder makes GHCi echo some
  marker lines around the output of any issued commands from Tricorder. When we
  receive back a reply that ends before seeing the ending marker, something's
  gone awry, and previously Tricorder would just display
  `Unexpected Exit "#~TRI-FINISH-1" Nothing` in a lot of these cases because we
  failed to read from GHCi.

### Changed

- Reduce upper bound on `Cabal` and `Cabal-syntax` dependencies. Version `3.18`
  bring with them breaking changes that Tricorder is not yet compatible with,
  so this is a necessary change.

## [0.4.1.0] - 2026-09-17

### Added

- Proper support for GHC 9.14.

### Fixed

- `tricorder ui` no longer shows "pending test suites" without any test suites.

## [0.4.0.0] - 2026-09-16

### Removed

- Support for GHC 9.14. A faulty CI setup incorrectly stated that we were
  building and testing successfully on GHC 9.14.

## [0.3.0.0] - 2026-09-15

### Added

- Support for GHC 9.14.

### Changed

- `tricorder source` no longer requires the daemon to evaluate source code.

### Fixed

- The daemon did not respect environment variables and configuration options
  that specified minimum logging levels. It was hard-coded to `INFO` by mistake.
- Tricorder did not expand wildcard entries in `cabal.project`'s `packages`
  list. So an entry like `packages/*` resulted in no packages being found.
  Tricorder now correctly mimics Cabal's behavior, and expands wildcards
  properly.

### Removed

- `tricorder log` no longer has the `--follow` option. Use something like
  `tricorder log --print-path | xargs tail -f` instead. There are better tools to
  handle following a text file as it is being written to rather than including
  an extremely simple facsimile of one in Tricorder.

## [0.2.2.3] - 2026-09-11

### Changed

- Require `tricorder-types ^>=0.3`.

## [0.2.2.2] - 2026-09-10

### Changed

- Require `effectful >=2.7 && <2.8`.
- Require `effectful-core >=2.7 && <2.8`.
- Require `effectful-plugin >=2.2 && <2.3`.

## [0.2.2.1] - 2026-09-09

### Fixed

- Build failure due to missing `AsRawUnit` class from `Atelier.Time`.

## [0.2.2.0] - 2026-09-05

### Added

- The daemon now shuts itself down after a period of inactivity, configurable
  with `idle_timeout_seconds` (defaults to 300 seconds; `0` disables it). Any
  client request resets the countdown, and a `tricorder ui` client's
  long-lived watch connection counts as continuous activity for as long as
  it's connected. See [Configuring Tricorder](/docs/configuring-tricorder.md)
  for more information.
- Use the `test_memory_limit` configuration value to specify the maximum memory
  a test suite is allowed to consume. This is enforced through GHC's `-M` RTS
  option.
- Hooks for running arbitrary shell scripts at certain points in time in the
  build process. See [Configuring Tricorder](/docs/configuring-tricorder.md)
  for more information.

### Fixed

- Unable to correctly parse `packages` lists in `cabal.project` files when the
  list was formatted as a single-line, comma-separated list.

## [0.2.1.0] - 2026-08-17

### Added

- Tricorder now respects all forms of `cabal.project` files, like
  `cabal.project.local` for example. See
  [Cabal's documentation on project description files](https://cabal.readthedocs.io/en/stable/cabal-project-description-file.html). ([#73](https://github.com/tweag/tricorder/issues/73))
- With `hpack` in `PATH`, Tricorder will now run `hpack` in the directory of
  any changed `package.yaml` file in the root of the project or any
  subdirectory. Control this behavior with the `generate_with_hpack`
  configuration.
- Tricorder will now restart the GHCi session when detecting changes to a
  project's `stack.yaml`.

## [0.2.0.1] - 2026-08-12

### Fixed

- `tricorder source` does not work without `cabal` in `PATH` (for `stack`
  projects, for example). Tricorder now fetches tarballs for source
  distributions manually with good old-fashioned HTTP instead of relying on
  `cabal fetch`. This means `tricorder source` works regardless whether `cabal`
  or `stack` is in `PATH`. (Still requires `ghc-pkg` to be in `PATH` though to
  resolve the module name to a package.)
- Incorrect repl command used for eval comments. This caused eval comments not
  to be able to use a module's top-level definitions in its expression.
- Auto-resolved targets are not compatible with `stack ghci` (and its alias
  `stack repl`). Targets are now automatically resolved with package name,
  `pkg:kind:name` for multi-package repos and just `name` for single-package
  repos, instead of just with the component name and kind `kind:name`. `stack
ghci` is not compatible with the form `kind:name` (but `cabal repl` is), but
  both of them are compatible with the fully qualified `pkg:kind:name` form. If
  you manually specify a `kind:name` target in your `stack` repo's
  `.tricorder.yaml` though, you are on your own!

## [0.2.0.0] - 2026-08-06

### Added

- The TUI can now restart the daemon — press `R` (the `restart_daemon` key
  event, rebindable like the others). It reconnects automatically once the
  fresh daemon is ready.
- Support for eval comments. See [Features of Tricorder - Eval Comments] for
  more information
- `tricorder eval-comments` subcommand.
- `tricorder log --print-path` prints the path to the current repo's Tricorder
  log file.

### Fixed

- No diagnostics are listed in single-package repos.
- Build loops on startup failure.

### Changed

- `tricorder source` now uses a package's sdist tarball from cabal's global
  cache instead of parsing Haddock-HTML, fetching them if necessary. This
  allows Tricorder to show sources for packages without documentation.

### Removed

- Observability and metrics stack.

## [0.1.1.0] - 2026-06-26

### Added

- Configurable `watch_exclusion_patterns` to exclude paths from the file
  watcher.
- The TUI now presents its different views as tabs.

### Fixed

- Terminate the whole cabal process group on shutdown, so children that trap
  `SIGINT` are no longer left running.
- Correct watch-directory scoping for bare package-name targets in a
  multi-package project.
- Building no longer fails for packages that use a custom prelude.
- Use the correct set of targets when constructing the build command.
- Surface location-less GHCi load failures (e.g. plugin errors) without
  reporting false positives.
- Clear stale diagnostics for failed executable and test `Main` modules.

## [0.1.0.1] - 2026-06-06

### Fixed

- Renamed the installed executable from `tricorder-exe` to `tricorder` so
  `cabal install tricorder` provides a binary matching the package name.

## [0.1.0.0] - 2026-06-05

### Added

- Initial release: daemon-based GHCi build monitor communicating over a Unix
  socket.
- Commands: `start`, `stop`, `status [--wait]`, `watch`.
- `status` outputs structured JSON with build phase, module count, duration,
  and messages; each message includes `severity`, `file`, `line`/`col`,
  `title` (first line), and `text` (full body).
- Auto-detects cabal/stack projects and builds the
  `cabal repl --enable-multi-repl` command.
- Parses `.cabal` files to resolve `hs-source-dirs` for targeted file watching.
- Configurable via `.tricorder.toml` (targets, debounce, log file, etc.).
- File watcher with debouncing; auto-restarts the GHCi session on crash
  (fixes ghcid's crash-on-file-removal bug).

[Features of Tricorder - Eval Comments]: ../docs/features-of-tricorder.md#eval-comments
[Configuring Tricorder]: /docs/configuring-tricorder.md
[unreleased]: https://github.com/tweag/tricorder/compare/tricorder-1.1.1.0...HEAD
[1.1.1.0]: https://github.com/tweag/tricorder/compare/tricorder-1.1.0.0...tricorder-1.1.1.0
[1.1.0.0]: https://github.com/tweag/tricorder/compare/tricorder-1.0.0.0...tricorder-1.1.0.0
[1.0.0.0]: https://github.com/tweag/tricorder/compare/tricorder-0.7.0.0...tricorder-1.0.0.0
[0.7.0.0]: https://github.com/tweag/tricorder/compare/tricorder-0.6.0.0...tricorder-0.7.0.0
[0.6.0.0]: https://github.com/tweag/tricorder/compare/tricorder-0.5.0.0...tricorder-0.6.0.0
[0.5.0.0]: https://github.com/tweag/tricorder/compare/tricorder-0.4.1.1...tricorder-0.5.0.0
[0.4.1.1]: https://github.com/tweag/tricorder/compare/tricorder-0.4.1.0...tricorder-0.4.1.1
[0.4.1.0]: https://github.com/tweag/tricorder/compare/tricorder-0.4.0.0...tricorder-0.4.1.0
[0.4.0.0]: https://github.com/tweag/tricorder/compare/tricorder-0.3.0.0...tricorder-0.4.0.0
[0.3.0.0]: https://github.com/tweag/tricorder/compare/tricorder-0.2.2.3...tricorder-0.3.0.0
[0.2.2.3]: https://github.com/tweag/tricorder/compare/tricorder-0.2.2.2...tricorder-0.2.2.3
[0.2.2.2]: https://github.com/tweag/tricorder/compare/tricorder-0.2.2.1...tricorder-0.2.2.2
[0.2.2.1]: https://github.com/tweag/tricorder/compare/tricorder-0.2.2.0...tricorder-0.2.2.1
[0.2.2.0]: https://github.com/tweag/tricorder/compare/tricorder-0.2.1.0...tricorder-0.2.2.0
[0.2.1.0]: https://github.com/tweag/tricorder/compare/tricorder-0.2.0.1...tricorder-0.2.1.0
[0.2.0.1]: https://github.com/tweag/tricorder/compare/tricorder-0.2.0.0...tricorder-0.2.0.1
[0.2.0.0]: https://github.com/tweag/tricorder/compare/tricorder-0.1.1.0...tricorder-0.2.0.0
[0.1.1.0]: https://github.com/tweag/tricorder/compare/tricorder-0.1.0.1...tricorder-0.1.1.0
[0.1.0.1]: https://github.com/tweag/tricorder/compare/tricorder-0.1.0.0...tricorder-0.1.0.1
[0.1.0.0]: https://github.com/tweag/tricorder/releases/tag/tricorder-0.1.0.0
