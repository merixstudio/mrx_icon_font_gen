import 'dart:math' as math;

/// An immutable 2D point with full `double` precision.
///
/// Used for the intermediate bezier math performed while converting SVG path
/// commands into TrueType glyph outlines. Unlike
/// `CoordinatePair`, it does not round its components, so it is safe to use in
/// recursive subdivision where rounding would accumulate error.
class Point {
  /// X-axis coordinate.
  final double x;

  /// Y-axis coordinate.
  final double y;

  /// Creates a [Point] with the given coordinates.
  const Point(
    this.x,
    this.y,
  );

  /// Returns the component-wise sum of this point and [other].
  Point operator +(Point other) => Point(x + other.x, y + other.y);

  /// Returns the component-wise difference of this point and [other].
  Point operator -(Point other) => Point(x - other.x, y - other.y);

  /// Returns this point with both components scaled by [factor].
  Point operator *(double factor) => Point(x * factor, y * factor);

  /// Returns the Euclidean length of this point treated as a vector.
  double get length => math.sqrt(x * x + y * y);

  @override
  bool operator ==(Object other) {
    if (other is! Point) {
      return false;
    }
    return x == other.x && y == other.y;
  }

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'Point($x, $y)';
}
