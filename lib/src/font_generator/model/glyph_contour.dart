import 'package:mrx_icon_font_gen/src/font_generator/model/glyph_point.dart';

/// A single closed contour of a TrueType glyph.
///
/// The contour is implicitly closed: the last point connects back to the first.
class GlyphContour {
  /// The ordered points that make up the contour.
  final List<GlyphPoint> points;

  /// Creates a [GlyphContour] from the given [points].
  const GlyphContour({
    required this.points,
  });

  @override
  bool operator ==(Object other) {
    if (other is! GlyphContour) {
      return false;
    }
    if (other.points.length != points.length) {
      return false;
    }
    for (int i = 0; i < points.length; i++) {
      if (other.points[i] != points[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(points);

  @override
  String toString() => 'GlyphContour(${points.length} points)';
}
