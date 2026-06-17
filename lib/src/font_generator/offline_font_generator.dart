import 'dart:io';
import 'dart:typed_data';

import 'package:mrx_icon_font_gen/src/config_generator/model/generator_options.dart';
import 'package:mrx_icon_font_gen/src/config_generator/model/glyph_definition.dart';
import 'package:mrx_icon_font_gen/src/font_generator/dart_class_generator.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/font_glyph.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/glyph.dart';
import 'package:mrx_icon_font_gen/src/font_generator/path_to_glyph_converter.dart';
import 'package:mrx_icon_font_gen/src/font_generator/ttf_font_builder.dart';
import 'package:mrx_icon_font_gen/src/util/string_util.dart';
import 'package:path/path.dart' as p;

/// Generates the icon font entirely offline: it converts each glyph definition
/// into a TrueType outline, assembles the `.ttf`, and writes the accompanying
/// Dart `IconData` class — the same two outputs the FlutterIcon service used to
/// return, without any network access.
class OfflineFontGenerator {
  /// The generator options (output paths and class name).
  final GeneratorOptions options;

  /// Creates an [OfflineFontGenerator].
  const OfflineFontGenerator({
    required this.options,
  });

  /// Builds the font and Dart class from [definitions] and writes both to disk.
  void generate(List<GlyphDefinition> definitions) {
    final PathToGlyphConverter converter = PathToGlyphConverter(
      ascent: TtfFontBuilder.ascent.toDouble(),
    );

    final List<FontGlyph> glyphs = [];
    for (final GlyphDefinition definition in definitions) {
      try {
        final GlyphOutline outline = converter.convert(
          definition.svgPath,
          advanceWidth: definition.width,
        );
        glyphs.add(
          FontGlyph(
            name: definition.name,
            codePoint: definition.code,
            outline: outline,
          ),
        );
      } on Object catch (error) {
        stderr.writeln('Failed to convert glyph "${definition.name}": $error');
        continue;
      }
    }

    final Uint8List ttf = TtfFontBuilder(
      familyName: options.className,
      glyphs: glyphs,
    ).build();
    final String ttfPath = p.join(options.outFont, '${options.className}.ttf');
    File(ttfPath)
      ..createSync(recursive: true)
      ..writeAsBytesSync(ttf, flush: true);
    stdout.writeln('Saved file "$ttfPath"');

    final String dartSource = DartClassGenerator(
      className: options.className,
      definitions: definitions,
    ).generate();
    final String dartPath = p.join(
      options.outFlutter,
      '${StringUtil.toSnakeCase(options.className)}.dart',
    );
    File(dartPath)
      ..createSync(recursive: true)
      ..writeAsStringSync(dartSource, flush: true);
    stdout.writeln('Saved file "$dartPath"');
  }
}
