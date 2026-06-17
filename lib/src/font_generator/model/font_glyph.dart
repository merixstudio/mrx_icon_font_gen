import 'package:mrx_icon_font_gen/src/font_generator/model/glyph.dart';

/// A drawable icon glyph: its Dart-safe [name], its Unicode [codePoint], and
/// its [outline].
class FontGlyph {
  /// The glyph name (used for the generated `IconData` field).
  final String name;

  /// The Unicode code point the glyph is mapped to (typically in the private
  /// use area starting at `0xE800`).
  final int codePoint;

  /// The glyph's outline.
  final GlyphOutline outline;

  /// Creates a [FontGlyph].
  const FontGlyph({
    required this.name,
    required this.codePoint,
    required this.outline,
  });

  @override
  bool operator ==(Object other) {
    if (other is! FontGlyph) {
      return false;
    }
    return name == other.name &&
        codePoint == other.codePoint &&
        outline == other.outline;
  }

  @override
  int get hashCode => Object.hash(name, codePoint, outline);

  @override
  String toString() =>
      'FontGlyph($name, 0x${codePoint.toRadixString(16)}, $outline)';
}
