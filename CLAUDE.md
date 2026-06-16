# CLAUDE.md

Guidance for Claude Code when working in this repository.

## Project

`mrx_icon_font_gen` — a Dart command-line application that generates an icon
font (TTF) and an accompanying Dart `IconData` class from a directory of SVG
files. SVG paths are parsed with `petitparser`, and the font is built via the
[FlutterIcon](https://www.fluttericon.com) web tool (`FlutterIconClient`), so
generation requires an internet connection.

- Entry point: `bin/mrx_icon_font_gen.dart`
- Main command: `create` (see `lib/src/command/create_command.dart`)
- Dart SDK: `>=3.0.0 <4.0.0`

## Common commands

```shell
dart pub get              # install dependencies
dart analyze              # static analysis / lint (uses package:lint)
dart test                 # run all unit tests
dart test test/unit-tests/path_parser/model/command_test.dart   # single test file
dart run bin/mrx_icon_font_gen.dart create   # run the generator locally
```

## Layout

- `lib/src/command/` — CLI command definitions
- `lib/src/parser/path/` — SVG path grammar and command/argument model
- `lib/src/config_generator/` — generates the Dart config / `IconData` output
- `lib/src/flutter_icon_client/` — uploads icons to FlutterIcon and downloads the font
- `lib/src/directory_scanner/`, `lib/src/util/`
- `test/unit-tests/` — mirrors `lib/src` structure

## Conventions (rules)

Derived from the existing code. Follow these when adding or changing code.

### Formatting & lint
- Lint is `package:lint` plus `require_trailing_commas` (`analysis_options.yaml`).
  Always end multi-line argument/collection lists with a trailing comma.
- Run `dart format .` and `dart analyze` before finishing; keep analyzer clean.

### Types & style
- Annotate types explicitly, including locals — `final String directory = ...`,
  `final List<File> files = ...`. Do not use bare `var` for locals.
- Prefer `final` for locals that are not reassigned.
- Use cascades (`..`) for sequential mutation/configuration of one object.

### Imports & public API
- Use absolute `package:mrx_icon_font_gen/...` imports, never relative imports.
- All implementation lives under `lib/src/` (private). Expose public API only by
  re-exporting from the barrel `lib/mrx_icon_font_gen.dart` with explicit
  `show` clauses — never widen exports implicitly.

### Classes & models
- Constructors use named parameters with `required` / `super.` forwarding;
  format them one-per-line with trailing commas.
- Models are effectively immutable: transformation methods (`normalize`,
  `applyTransformation`, `abs`, …) return new instances rather than mutating.
- For value types, override both `operator ==` and `hashCode`; build `hashCode`
  with `Object.hash(...)`.
- Back mutable/lazy state with private fields exposed through getters. When a
  getter requires prior initialization (e.g. `parse()`), throw a `StateError`
  with a clear message instead of returning null.
- Write `///` doc comments on public classes and members describing behavior
  and parameter contracts.

### Error handling
- In pipeline/command code, surface recoverable problems via an `error` field
  and `stderr.writeln(...)`, then `continue`, rather than throwing — see
  `IconFile` and `CreateCommand`.

### Tests
- Tests live under `test/unit-tests/` and mirror the `lib/src` tree.
- Import the public barrel (`package:mrx_icon_font_gen/mrx_icon_font_gen.dart`)
  plus `package:test/test.dart`.
- Group related cases with `group(...)`; name `test(...)` cases descriptively
  (e.g. `'Construct with {command: "M"}'`).
- Use matchers: `equals`, `isA<T>()`, `throwsA(isA<T>())`, `isNot(...)`.
- Put reusable fixture builders as private top-level `_buildX()` functions at
  the bottom of the test file.
- Cover equality explicitly with dedicated `hashCode` and `== operator` tests.
