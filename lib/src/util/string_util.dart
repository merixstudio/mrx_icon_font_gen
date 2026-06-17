/// String helpers shared across the generator.
class StringUtil {
  StringUtil._();

  /// Converts a `PascalCase`/`camelCase` [name] to `snake_case`.
  ///
  /// Used to derive the generated Dart file name from the icon class name
  /// (e.g. `AppIcons` -> `app_icons`).
  static String toSnakeCase(String name) {
    final RegExp exp = RegExp('(?<=[a-z])[A-Z]');
    return name
        .replaceAllMapped(exp, (Match m) => '_${m.group(0) ?? ''}')
        .toLowerCase();
  }
}
