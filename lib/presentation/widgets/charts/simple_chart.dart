import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/utils/stats_calculator.dart';

/// Biểu đồ cột hoặc đường cho số từ đã học theo ngày/tuần/tháng. Có animation khi vẽ.
class SimpleChart extends StatelessWidget {
  const SimpleChart({
    super.key,
    required this.buckets,
    required this.isLine,
    this.height = 220,
  });

  final List<ChartBucket> buckets;
  final bool isLine;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final signature = '$isLine-${buckets.map((b) => '${b.label}:${b.value}').join(',')}';

    return SizedBox(
      height: height,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        key: ValueKey(signature),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => CustomPaint(
          painter: _ChartPainter(
            buckets: buckets,
            isLine: isLine,
            progress: progress,
            color: scheme.primary,
            gridColor: scheme.outlineVariant,
            textColor: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.buckets,
    required this.isLine,
    required this.progress,
    required this.color,
    required this.gridColor,
    required this.textColor,
  });

  final List<ChartBucket> buckets;
  final bool isLine;
  final double progress;
  final Color color;
  final Color gridColor;
  final Color textColor;

  static const double _left = 30;
  static const double _bottom = 26;
  static const double _top = 18;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;

    final chartW = size.width - _left;
    final chartH = size.height - _bottom - _top;
    final maxValue = buckets.map((b) => b.value).fold<int>(0, math.max);
    final niceMax = math.max(4, ((maxValue + 3) ~/ 4) * 4);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = _top + chartH * (1 - i / 4);
      canvas.drawLine(Offset(_left, y), Offset(size.width, y), gridPaint);
      _text(canvas, '${niceMax * i ~/ 4}', Offset(_left - 6, y), alignRight: true);
    }

    final slot = chartW / buckets.length;

    for (var i = 0; i < buckets.length; i++) {
      final cx = _left + slot * (i + 0.5);
      _text(canvas, buckets[i].label, Offset(cx, size.height - _bottom / 2 + 2),
          center: true);
    }

    if (isLine) {
      _paintLine(canvas, slot, chartH, niceMax);
    } else {
      _paintBars(canvas, slot, chartH, niceMax);
    }
  }

  void _paintBars(Canvas canvas, double slot, double chartH, int niceMax) {
    final paint = Paint()..color = color;
    final barW = slot * 0.55;

    for (var i = 0; i < buckets.length; i++) {
      final v = buckets[i].value;
      final h = chartH * (v / niceMax) * progress;
      final cx = _left + slot * (i + 0.5);
      final bottom = _top + chartH;
      if (v > 0) {
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - barW / 2, bottom - h, barW, h),
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        );
        canvas.drawRRect(rect, paint);
        _text(canvas, '$v', Offset(cx, bottom - h - 8), center: true);
      }
    }
  }

  void _paintLine(Canvas canvas, double slot, double chartH, int niceMax) {
    final points = <Offset>[
      for (var i = 0; i < buckets.length; i++)
        Offset(
          _left + slot * (i + 0.5),
          _top + chartH * (1 - buckets[i].value / niceMax * progress),
        ),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }

    final area = Path.from(path)
      ..lineTo(points.last.dx, _top + chartH)
      ..lineTo(points.first.dx, _top + chartH)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withAlpha(40));

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );

    final dot = Paint()..color = color;
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(points[i], 4, dot);
      if (buckets[i].value > 0) {
        _text(canvas, '${buckets[i].value}', points[i].translate(0, -14), center: true);
      }
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Offset anchor, {
    bool center = false,
    bool alignRight = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontSize: 11, color: textColor)),
      textDirection: TextDirection.ltr,
    )..layout();

    var dx = anchor.dx;
    if (center) dx -= tp.width / 2;
    if (alignRight) dx -= tp.width;
    tp.paint(canvas, Offset(dx, anchor.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.progress != progress ||
      old.isLine != isLine ||
      old.buckets != buckets ||
      old.color != color;
}
