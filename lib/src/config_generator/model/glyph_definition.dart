import 'package:mrx_icon_font_gen/src/parser/path/model/command.dart';

/// A single resolved icon: its content [uid], its Dart-safe [name], the
/// Unicode [code] point it is assigned, the normalized SVG path it draws, and
/// its advance [width].
///
/// Produced once by `ConfigGenerator.buildDefinitions()` and consumed by every
/// downstream output (the fontello `config.json`, the offline TTF builder and
/// the generated Dart `IconData` class) so that names and code points stay
/// consistent across all of them.
class GlyphDefinition {
  /// The MD5 hash of the source SVG file content.
  final String uid;

  /// The Dart-safe glyph name (used as the `IconData` field name and CSS name).
  final String name;

  /// The assigned Unicode code point (typically in the private use area).
  final int code;

  /// The parsed, normalized SVG path commands (1000-unit coordinate space).
  final List<Command> svgPath;

  /// The advance width, rounded to whole font units.
  final int width;

  /// Creates a [GlyphDefinition].
  const GlyphDefinition({
    required this.uid,
    required this.name,
    required this.code,
    required this.svgPath,
    required this.width,
  });
}
