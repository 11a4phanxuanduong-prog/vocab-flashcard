import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../providers/locale_provider.dart';

class PieSlice {
  const PieSlice({required this.label, required this.value, required this.color});

  final String label;
  final int value;
  final Color color;
}

/// Biểu đồ tròn dạng vòng (donut) kèm chú thích.
class RingPieChart extends StatelessWidget {
  const RingPieChart({super.key, required this.slices, this.size = 160});

  final List<PieSlice> slices;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = slices.fold<int>(0, (a, s) => a + s.value);

    return Wrap(
      spacing: 24,
      runSpacing: 16,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: TweenAnimationBuilder<double>(
            key: ValueKey(slices.map((s) => s.value).join(',')),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => CustomPaint(
              painter: _PiePainter(
                slices: slices,
                progress: progress,
                emptyColor: theme.colorScheme.surfaceContainerHighest,
              ),
              child: Center(
                child: Text(
                  context.tr('$total\ntừ', '$total\nwords'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final s in slices)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(color: s.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${s.label}: ${s.value}'
                        '${total == 0 ? '' : ' (${(s.value * 100 / total).round()}%)'}',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PiePainter extends CustomPainter {
  _PiePainter({
    required this.slices,
    required this.progress,
    required this.emptyColor,
  });

  final List<PieSlice> slices;
  final double progress;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.18;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final total = slices.fold<int>(0, (a, s) => a + s.value);

    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = emptyColor;

    if (total == 0) {
      canvas.drawArc(rect, 0, math.pi * 2, false, base);
      return;
    }

    var start = -math.pi / 2;
    for (final s in slices) {
      if (s.value == 0) continue;
      final sweep = math.pi * 2 * (s.value / total) * progress;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = s.color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_PiePainter old) =>
      old.progress != progress || old.slices != slices;
}
