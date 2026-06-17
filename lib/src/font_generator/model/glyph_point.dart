/// A single point of a TrueType glyph contour, in font units.
///
/// TrueType outlines are described by quadratic b-splines: [onCurve] points lie
/// on the outline, while off-curve points are quadratic bezier control points.
class GlyphPoint {
  /// X-axis coordinate, in font units.
  final int x;

  /// Y-axis coordinate, in font units.
  final int y;

  /// Whether the point lies on the outline (`true`) or is an off-curve control
  /// point (`false`).
  final bool onCurve;

  /// Creates a [GlyphPoint].
  const GlyphPoint({
    required this.x,
    required this.y,
    required this.onCurve,
  });

  @override
  bool operator ==(Object other) {
    if (other is! GlyphPoint) {
      return false;
    }
    return x == other.x && y == other.y && onCurve == other.onCurve;
  }

  @override
  int get hashCode => Object.hash(x, y, onCurve);

  @override
  String toString() =>
      'GlyphPoint(x: $x, y: $y, ${onCurve ? 'on' : 'off'}-curve)';
}
