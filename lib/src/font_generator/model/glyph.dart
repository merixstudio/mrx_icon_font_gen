import 'package:mrx_icon_font_gen/src/font_generator/model/glyph_contour.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/glyph_point.dart';

/// The outline of a single glyph: its contours plus its horizontal advance.
///
/// Coordinates are in font units (1000 units per em for the fonts produced by
/// this tool) and follow the TrueType convention of Y increasing upwards.
class GlyphOutline {
  /// The closed contours that make up the glyph. An empty list represents a
  /// blank glyph such as `.notdef`.
  final List<GlyphContour> contours;

  /// The horizontal advance width of the glyph, in font units.
  final int advanceWidth;

  /// Creates a [GlyphOutline].
  const GlyphOutline({
    required this.contours,
    required this.advanceWidth,
  });

  /// Whether the glyph has no contours (a blank glyph).
  bool get isEmpty => contours.isEmpty;

  Iterable<GlyphPoint> get _allPoints =>
      contours.expand((GlyphContour c) => c.points);

  /// The smallest X coordinate across all contour points, or `0` when blank.
  int get xMin => isEmpty ? 0 : _allPoints.map((p) => p.x).reduce(_min);

  /// The smallest Y coordinate across all contour points, or `0` when blank.
  int get yMin => isEmpty ? 0 : _allPoints.map((p) => p.y).reduce(_min);

  /// The largest X coordinate across all contour points, or `0` when blank.
  int get xMax => isEmpty ? 0 : _allPoints.map((p) => p.x).reduce(_max);

  /// The largest Y coordinate across all contour points, or `0` when blank.
  int get yMax => isEmpty ? 0 : _allPoints.map((p) => p.y).reduce(_max);

  /// The total number of points across every contour.
  int get pointCount => _allPoints.length;

  static int _min(int a, int b) => a < b ? a : b;

  static int _max(int a, int b) => a > b ? a : b;

  @override
  bool operator ==(Object other) {
    if (other is! GlyphOutline) {
      return false;
    }
    if (other.advanceWidth != advanceWidth ||
        other.contours.length != contours.length) {
      return false;
    }
    for (int i = 0; i < contours.length; i++) {
      if (other.contours[i] != contours[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(advanceWidth, Object.hashAll(contours));

  @override
  String toString() =>
      'GlyphOutline(${contours.length} contours, advance: $advanceWidth)';
}
