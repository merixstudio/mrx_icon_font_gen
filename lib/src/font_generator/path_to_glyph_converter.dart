import 'package:mrx_icon_font_gen/src/font_generator/geometry/cubic_to_quadratic.dart';
import 'package:mrx_icon_font_gen/src/font_generator/geometry/point.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/glyph.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/glyph_contour.dart';
import 'package:mrx_icon_font_gen/src/font_generator/model/glyph_point.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/arguments/coordinate_pair.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/arguments/coordinate_pair_sequence.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/arguments/curve_to_coordinate_sequence.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/arguments/quadratic_bezier_curve_to_coordinate_sequence.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/arguments/smooth_curve_to_coordinate_sequence.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/command.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/commands/close_path_command.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/commands/curve_to_command.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/commands/line_to_command.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/commands/move_to_command.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/commands/quadratic_bezier_curve_to_command.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/commands/smooth_curve_to_command.dart';
import 'package:mrx_icon_font_gen/src/parser/path/model/commands/smooth_quadratic_bezier_curve_to_command.dart';

/// Converts a parsed, normalized SVG path (a `List<Command>` from
/// `IconFile.svgPath`) into a TrueType [GlyphOutline].
///
/// The converter:
///  * resolves relative commands and the implicit control points of smooth
///    curves (`S`/`T`) to absolute coordinates,
///  * lowers cubic beziers (`C`/`S`) to quadratics (the only curve TrueType
///    supports), using [cubicToQuadratic],
///  * flips the Y axis from SVG image space (Y down, origin at the top) to font
///    space (Y up, origin on the baseline) via `y' = ascent - y`,
///  * rounds coordinates to integer font units,
///  * starts a new contour on every `moveto` and closes the current one on
///    `closepath`.
///
/// The input is expected to be the output of `IconFile.parse()`, where
/// horizontal/vertical lines have already been lowered to `L` and elliptical
/// arcs to `C`. Encountering any other command type throws a [StateError].
class PathToGlyphConverter {
  /// The font ascent used for the Y-axis flip. Matches the value written into
  /// the font's metrics tables.
  final double ascent;

  /// The maximum cubic-to-quadratic deviation, in font units.
  final double tolerance;

  /// Creates a [PathToGlyphConverter].
  const PathToGlyphConverter({
    this.ascent = 850,
    this.tolerance = 0.5,
  });

  /// Converts [commands] into a [GlyphOutline] with the given [advanceWidth].
  GlyphOutline convert(
    List<Command> commands, {
    required int advanceWidth,
  }) {
    final List<GlyphContour> contours = [];
    List<GlyphPoint>? current;
    double penX = 0;
    double penY = 0;
    double startX = 0;
    double startY = 0;
    Point? prevCubicControl;
    Point? prevQuadControl;

    void flush() {
      if (current != null && current!.isNotEmpty) {
        contours.add(GlyphContour(points: current!));
      }
      current = null;
    }

    GlyphPoint point(double x, double y, {required bool onCurve}) => GlyphPoint(
          x: x.round(),
          y: (ascent - y).round(),
          onCurve: onCurve,
        );

    void ensureContour() {
      current ??= [point(penX, penY, onCurve: true)];
    }

    void addQuadratic(Point control, Point end) {
      ensureContour();
      current!
        ..add(point(control.x, control.y, onCurve: false))
        ..add(point(end.x, end.y, onCurve: true));
    }

    Point reflect(Point control) =>
        Point(2 * penX - control.x, 2 * penY - control.y);

    void addCubic(Point c1, Point c2, Point end) {
      final List<QuadraticSegment> segments = cubicToQuadratic(
        p0: Point(penX, penY),
        p1: c1,
        p2: c2,
        p3: end,
        tolerance: tolerance,
      );
      for (final QuadraticSegment segment in segments) {
        addQuadratic(segment.control, segment.end);
      }
    }

    for (final Command command in commands) {
      final bool absolute = command.isAbsolute;
      if (command is MoveToCommand) {
        flush();
        final List<CoordinatePair> pairs =
            (command.commandArguments! as CoordinatePairSequence)
                .coordinatePairs;
        final CoordinatePair first = pairs.first;
        if (absolute) {
          penX = first.x;
          penY = first.y;
        } else {
          penX += first.x;
          penY += first.y;
        }
        startX = penX;
        startY = penY;
        current = [point(penX, penY, onCurve: true)];
        for (final CoordinatePair pair in pairs.skip(1)) {
          if (absolute) {
            penX = pair.x;
            penY = pair.y;
          } else {
            penX += pair.x;
            penY += pair.y;
          }
          current!.add(point(penX, penY, onCurve: true));
        }
        prevCubicControl = null;
        prevQuadControl = null;
      } else if (command is LineToCommand) {
        ensureContour();
        for (final CoordinatePair pair
            in (command.commandArguments! as CoordinatePairSequence)
                .coordinatePairs) {
          if (absolute) {
            penX = pair.x;
            penY = pair.y;
          } else {
            penX += pair.x;
            penY += pair.y;
          }
          current!.add(point(penX, penY, onCurve: true));
        }
        prevCubicControl = null;
        prevQuadControl = null;
      } else if (command is CurveToCommand) {
        for (final CoordinatePairTriplet triplet
            in (command.commandArguments! as CurveToCoordinateSequence)
                .coordinatePairTriplets) {
          final List<CoordinatePair> cp = triplet.coordinatePairs;
          final Point c1 = _resolve(cp[0], penX, penY, absolute: absolute);
          final Point c2 = _resolve(cp[1], penX, penY, absolute: absolute);
          final Point end = _resolve(cp[2], penX, penY, absolute: absolute);
          addCubic(c1, c2, end);
          prevCubicControl = c2;
          penX = end.x;
          penY = end.y;
        }
        prevQuadControl = null;
      } else if (command is SmoothCurveToCommand) {
        for (final CoordinatePairDouble pair
            in (command.commandArguments! as SmoothCurveToCoordinateSequence)
                .coordinatePairDoubles) {
          final List<CoordinatePair> cp = pair.coordinatePairs;
          final Point c1 = prevCubicControl != null
              ? reflect(prevCubicControl)
              : Point(penX, penY);
          final Point c2 = _resolve(cp[0], penX, penY, absolute: absolute);
          final Point end = _resolve(cp[1], penX, penY, absolute: absolute);
          addCubic(c1, c2, end);
          prevCubicControl = c2;
          penX = end.x;
          penY = end.y;
        }
        prevQuadControl = null;
      } else if (command is QuadraticBezierCurveToCommand) {
        for (final CoordinatePairDouble pair in (command.commandArguments!
                as QuadraticBezierCurveToCoordinateSequence)
            .coordinatePairDoubles) {
          final Point control =
              _resolve(pair.coordinatePairs[0], penX, penY, absolute: absolute);
          final Point end =
              _resolve(pair.coordinatePairs[1], penX, penY, absolute: absolute);
          addQuadratic(control, end);
          prevQuadControl = control;
          penX = end.x;
          penY = end.y;
        }
        prevCubicControl = null;
      } else if (command is SmoothQuadraticBezierCurveToCommand) {
        for (final CoordinatePair pair
            in (command.commandArguments! as CoordinatePairSequence)
                .coordinatePairs) {
          final Point control = prevQuadControl != null
              ? reflect(prevQuadControl)
              : Point(penX, penY);
          final Point end = _resolve(pair, penX, penY, absolute: absolute);
          addQuadratic(control, end);
          prevQuadControl = control;
          penX = end.x;
          penY = end.y;
        }
        prevCubicControl = null;
      } else if (command is ClosePathCommand) {
        flush();
        penX = startX;
        penY = startY;
        prevCubicControl = null;
        prevQuadControl = null;
      } else {
        throw StateError(
          'Unsupported command "${command.command}" in parsed path. Expected '
          'only M/L/C/S/Q/T/Z after IconFile.parse().',
        );
      }
    }
    flush();

    return GlyphOutline(
      contours: contours,
      advanceWidth: advanceWidth,
    );
  }

  /// Resolves a [pair] to absolute coordinates, treating it as an offset from
  /// the pen position `(penX, penY)` when [absolute] is `false`.
  static Point _resolve(
    CoordinatePair pair,
    double penX,
    double penY, {
    required bool absolute,
  }) {
    if (absolute) {
      return Point(pair.x, pair.y);
    }
    return Point(penX + pair.x, penY + pair.y);
  }
}
