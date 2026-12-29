import 'package:gisava/core/theme/gisava_colors.dart';
import 'package:gisava/core/theme/gisava_theme.dart';
import 'package:material_ui/material_ui.dart';

/// GISAVA brand emblem: small botanical tiles gathering upward into a steady
/// whole, representing gradual, intentional saving.
class GisavaMark extends StatelessWidget {
  const GisavaMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    return Semantics(
      label: 'Gisava emblem',
      child: CustomPaint(
        size: Size.square(size),
        painter: _GisavaMarkPainter(
          primary: colors.forest,
          leaf: colors.leaf,
          ochre: colors.ochre,
          surfaceMuted: colors.surfaceMuted,
        ),
      ),
    );
  }
}

class _GisavaMarkPainter extends CustomPainter {
  const _GisavaMarkPainter({
    required this.primary,
    required this.leaf,
    required this.ochre,
    required this.surfaceMuted,
  });

  final Color primary;
  final Color leaf;
  final Color ochre;
  final Color surfaceMuted;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 10;
    final radius = Radius.circular(unit * 1.1);

    void drawTile(double x, double y, double w, double h, Color color) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x * unit, y * unit, w * unit, h * unit),
        radius,
      );
      canvas.drawRRect(rect, Paint()..color = color);
    }

    // Foundation tiles along the bottom
    drawTile(0.6, 5.8, 4.1, 3.6, primary);
    drawTile(5.3, 4.4, 4.1, 5.0, primary.withValues(alpha: 0.85));

    // Growing middle layer
    drawTile(0.6, 2.5, 4.1, 2.7, leaf);
    drawTile(5.3, 1.4, 4.1, 2.4, surfaceMuted);

    // Quiet warm milestone stone at the crown
    drawTile(2.2, 0.4, 2.5, 1.5, ochre);
  }

  @override
  bool shouldRepaint(covariant _GisavaMarkPainter oldDelegate) {
    return oldDelegate.primary != primary ||
        oldDelegate.leaf != leaf ||
        oldDelegate.ochre != ochre ||
        oldDelegate.surfaceMuted != surfaceMuted;
  }
}

/// Signature "A Little More, Every Day" mosaic representing gradual accumulation.
/// Renders gracefully when [fillFraction] is 0.0 (calm open tiles) and fills
/// progressively as verified savings or goal progress grows.
class AccumulationMosaic extends StatelessWidget {
  const AccumulationMosaic({
    super.key,
    required this.fillFraction,
    this.depositCount = 0,
    this.height = 92,
  });

  final double fillFraction;
  final int depositCount;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.gisavaColors;
    final clamped = fillFraction.clamp(0.0, 1.0);
    final duration = GisavaMotion.duration(context, GisavaMotion.slow);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamped),
      duration: duration,
      curve: GisavaMotion.standard,
      builder: (context, animatedFill, _) {
        return CustomPaint(
          size: Size(double.infinity, height),
          painter: _AccumulationMosaicPainter(
            fill: animatedFill,
            depositCount: depositCount,
            colors: colors,
          ),
        );
      },
    );
  }
}

class _AccumulationMosaicPainter extends CustomPainter {
  const _AccumulationMosaicPainter({
    required this.fill,
    required this.depositCount,
    required this.colors,
  });

  final double fill;
  final int depositCount;
  final GisavaColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    const columns = 7;
    const rows = 3;
    const gap = 6.0;

    final tileWidth = (size.width - (columns - 1) * gap) / columns;
    final tileHeight = (size.height - (rows - 1) * gap) / rows;
    final totalTiles = columns * rows;

    // Determine how many tiles are softly filled from bottom-left upward.
    final activeExact = fill > 0
        ? (fill * totalTiles).clamp(1.0, totalTiles.toDouble())
        : (depositCount > 0
              ? depositCount.clamp(1, totalTiles).toDouble()
              : 0.0);

    var index = 0;
    for (var row = rows - 1; row >= 0; row--) {
      for (var col = 0; col < columns; col++) {
        final left = col * (tileWidth + gap);
        final top = row * (tileHeight + gap);
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, tileWidth, tileHeight),
          const Radius.circular(7),
        );

        final tileOrder = index;
        final isFilled = tileOrder < activeExact.floor();
        final isPartial = !isFilled && tileOrder < activeExact;

        if (isFilled) {
          final color = _tileColor(row: row, col: col);
          canvas.drawRRect(rect, Paint()..color = color);
        } else if (isPartial) {
          canvas.drawRRect(rect, Paint()..color = colors.surfaceMuted);
          final partialFraction = (activeExact - tileOrder).clamp(0.15, 1.0);
          canvas.drawRRect(
            rect,
            Paint()..color = colors.leaf.withValues(alpha: partialFraction),
          );
        } else {
          canvas.drawRRect(
            rect,
            Paint()..color = colors.surfaceMuted.withValues(alpha: 0.72),
          );
          canvas.drawRRect(
            rect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = colors.border.withValues(alpha: 0.75),
          );
        }
        index++;
      }
    }
  }

  Color _tileColor({required int row, required int col}) {
    if (row == 0 && col == columnsLastIndex) {
      return colors.ochre;
    }
    if (row == 2) {
      return colors.forest;
    }
    if (row == 1) {
      return colors.forest.withValues(alpha: 0.72);
    }
    return colors.leaf;
  }

  static const int columnsLastIndex = 6;

  @override
  bool shouldRepaint(covariant _AccumulationMosaicPainter oldDelegate) {
    return oldDelegate.fill != fill ||
        oldDelegate.depositCount != depositCount ||
        oldDelegate.colors != colors;
  }
}
