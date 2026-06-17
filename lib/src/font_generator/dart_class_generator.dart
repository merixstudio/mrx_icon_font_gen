import 'package:mrx_icon_font_gen/src/config_generator/model/glyph_definition.dart';

/// Generates the Dart `IconData` class for the font.
///
/// This replaces the `.dart` file that the FlutterIcon service used to return,
/// producing the same shape (a private-constructor class exposing one
/// `static const IconData` per icon) so existing call sites keep working.
class DartClassGenerator {
  /// The icon class name (also the font family).
  final String className;

  /// The resolved glyph definitions, in code-point order.
  final List<GlyphDefinition> definitions;

  /// Creates a [DartClassGenerator].
  const DartClassGenerator({
    required this.className,
    required this.definitions,
  });

  /// Returns the Dart source for the icon class.
  String generate() {
    final StringBuffer buffer = StringBuffer()
      ..writeln(
        '// ignore_for_file: unused_field, dangling_library_doc_comments, '
        'use_late_for_private_fields_and_variables, constant_identifier_names',
      )
      ..writeln()
      ..writeln('/// Flutter icons $className')
      ..writeln('/// This font was generated offline by mrx_icon_font_gen.')
      ..writeln('///')
      ..writeln('/// To use this font, place it in your fonts/ directory and '
          'include the')
      ..writeln('/// following in your pubspec.yaml')
      ..writeln('///')
      ..writeln('/// flutter:')
      ..writeln('///   fonts:')
      ..writeln('///    - family:  $className')
      ..writeln('///      fonts:')
      ..writeln('///       - asset: fonts/$className.ttf')
      ..writeln('///')
      ..writeln("import 'package:flutter/widgets.dart';")
      ..writeln()
      ..writeln('class $className {')
      ..writeln('  $className._();')
      ..writeln()
      ..writeln("  static const _kFontFam = '$className';")
      ..writeln('  static const String? _kFontPkg = null;')
      ..writeln();
    for (final GlyphDefinition definition in definitions) {
      final String hex = '0x${definition.code.toRadixString(16)}';
      buffer.writeln(
        '  static const IconData ${definition.name} = '
        'IconData($hex, fontFamily: _kFontFam);',
      );
    }
    buffer.writeln('}');
    return buffer.toString();
  }
}
