import 'package:mrx_icon_font_gen/mrx_icon_font_gen.dart';
import 'package:test/test.dart';

void main() {
  group('cubicToQuadratic', () {
    test('returns a single segment for a degree-elevated quadratic', () {
      // A quadratic with control Q=(0,100) elevated to a cubic.
      const Point p0 = Point(0, 0);
      const Point q = Point(0, 100);
      const Point p3 = Point(100, 100);
      final Point p1 = p0 + (q - p0) * (2 / 3);
      final Point p2 = p3 + (q - p3) * (2 / 3);

      final List<QuadraticSegment> segments = cubicToQuadratic(
        p0: p0,
        p1: p1,
        p2: p2,
        p3: p3,
      );

      expect(segments.length, equals(1));
      expect(pointsClose(segments.single.control, q), isTrue);
      expect(pointsClose(segments.single.end, p3), isTrue);
    });

    test('preserves endpoints exactly', () {
      const Point p0 = Point(10, 20);
      const Point p3 = Point(310, 420);
      final List<QuadraticSegment> segments = cubicToQuadratic(
        p0: p0,
        p1: const Point(100, 0),
        p2: const Point(200, 500),
        p3: p3,
      );
      expect(segments.last.end, equals(p3));
    });

    test('subdivides a curved cubic into multiple quadratics', () {
      final List<QuadraticSegment> segments = cubicToQuadratic(
        p0: const Point(0, 0),
        p1: const Point(0, 1000),
        p2: const Point(1000, 1000),
        p3: const Point(1000, 0),
      );
      expect(segments.length, greaterThan(1));
    });

    test('a tighter tolerance yields at least as many segments', () {
      List<QuadraticSegment> countFor(double tolerance) => cubicToQuadratic(
            p0: const Point(0, 0),
            p1: const Point(0, 1000),
            p2: const Point(1000, 1000),
            p3: const Point(1000, 0),
            tolerance: tolerance,
          );
      expect(countFor(0.1).length, greaterThanOrEqualTo(countFor(5.0).length));
    });

    test('quadratic chain stays close to the cubic everywhere', () {
      const Point p0 = Point(0, 0);
      const Point p1 = Point(0, 300);
      const Point p2 = Point(300, 300);
      const Point p3 = Point(300, 0);
      const double tolerance = 0.5;
      final List<QuadraticSegment> segments = cubicToQuadratic(
        p0: p0,
        p1: p1,
        p2: p2,
        p3: p3,
      );

      // Flatten the quadratic chain into a dense polyline.
      final List<Point> chain = [p0];
      Point start = p0;
      for (final QuadraticSegment segment in segments) {
        for (int i = 1; i <= 500; i++) {
          final double t = i / 500;
          final double mt = 1 - t;
          chain.add(
            start * (mt * mt) +
                segment.control * (2 * mt * t) +
                segment.end * (t * t),
          );
        }
        start = segment.end;
      }

      // Every sampled point of the cubic must be near the chain.
      double worst = 0;
      for (int i = 0; i <= 200; i++) {
        final double t = i / 200;
        final double mt = 1 - t;
        final Point cubic = p0 * (mt * mt * mt) +
            p1 * (3 * mt * mt * t) +
            p2 * (3 * mt * t * t) +
            p3 * (t * t * t);
        double best = double.infinity;
        for (final Point c in chain) {
          final double d = (c - cubic).length;
          if (d < best) {
            best = d;
          }
        }
        if (best > worst) {
          worst = best;
        }
      }
      expect(worst, lessThan(2 * tolerance));
    });
  });
}
