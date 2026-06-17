import 'package:mrx_icon_font_gen/src/font_generator/geometry/point.dart';

/// A quadratic bezier segment defined by a single [control] point and an [end]
/// point. The start point is implied by the previous segment (or the contour's
/// current position).
class QuadraticSegment {
  /// The off-curve control point.
  final Point control;

  /// The on-curve end point.
  final Point end;

  /// Creates a [QuadraticSegment].
  const QuadraticSegment({
    required this.control,
    required this.end,
  });

  @override
  bool operator ==(Object other) {
    if (other is! QuadraticSegment) {
      return false;
    }
    return control == other.control && end == other.end;
  }

  @override
  int get hashCode => Object.hash(control, end);

  @override
  String toString() => 'QuadraticSegment(control: $control, end: $end)';
}

/// The maximum deviation, per unit of the cubic's "third difference" vector,
/// between a cubic bezier and the single quadratic that best approximates it.
///
/// Equal to `sqrt(3) / 36`.
const double _errorFactor = 0.04811252243246881;

/// Approximates the cubic bezier `p0 -> p1 -> p2 -> p3` with a list of
/// quadratic segments whose combined deviation from the cubic stays within
/// [tolerance] font units.
///
/// TrueType `glyf` outlines support only quadratic curves, so every SVG cubic
/// (`C`/`S`) must be lowered to one or more quadratics before it can be encoded.
///
/// A cubic that is already a degree-elevated quadratic is returned as a single
/// segment with no error. Otherwise the cubic is recursively split in half
/// until each sub-curve is flat enough to be represented by one quadratic.
List<QuadraticSegment> cubicToQuadratic({
  required Point p0,
  required Point p1,
  required Point p2,
  required Point p3,
  double tolerance = 0.5,
}) {
  // The quadratic control point that best fits the cubic is the average of the
  // two control points implied by each endpoint tangent.
  final Point control = (p1 * 3 - p0 + p2 * 3 - p3) * 0.25;
  // The "third difference" of the cubic; its magnitude is zero when the cubic
  // is exactly a quadratic.
  final Point delta = p0 - p1 * 3 + p2 * 3 - p3;
  final double error = _errorFactor * delta.length;
  if (error <= tolerance) {
    return [
      QuadraticSegment(
        control: control,
        end: p3,
      ),
    ];
  }
  // Subdivide at t = 0.5 using de Casteljau and recurse on both halves.
  final Point p01 = (p0 + p1) * 0.5;
  final Point p12 = (p1 + p2) * 0.5;
  final Point p23 = (p2 + p3) * 0.5;
  final Point p012 = (p01 + p12) * 0.5;
  final Point p123 = (p12 + p23) * 0.5;
  final Point p0123 = (p012 + p123) * 0.5;
  return [
    ...cubicToQuadratic(
      p0: p0,
      p1: p01,
      p2: p012,
      p3: p0123,
      tolerance: tolerance,
    ),
    ...cubicToQuadratic(
      p0: p0123,
      p1: p123,
      p2: p23,
      p3: p3,
      tolerance: tolerance,
    ),
  ];
}

/// Returns whether [a] and [b] are within [epsilon] of each other on both axes.
///
/// Exposed as a small helper for tests and call sites that need approximate
/// point comparison after floating-point math.
bool pointsClose(
  Point a,
  Point b, {
  double epsilon = 1e-9,
}) {
  return (a.x - b.x).abs() <= epsilon && (a.y - b.y).abs() <= epsilon;
}
