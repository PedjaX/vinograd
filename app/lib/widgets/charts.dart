import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

const _rainColor = Color(0xFF2F6FA8);
const _rainSoft = Color(0xFFA9C7E3);

/// Stubići kiše po danima. Dani od [highlightFrom] su tamniji
/// (npr. od poslednjeg prskanja).
class RainBars extends StatelessWidget {
  const RainBars({
    super.key,
    required this.values,
    required this.firstLabel,
    required this.lastLabel,
    this.highlightFrom,
    this.height = 110,
  });

  final List<double> values;
  final String firstLabel;
  final String lastLabel;
  final int? highlightFrom;
  final double height;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(fontSize: 13, color: AppColors.muted, fontWeight: FontWeight.w700);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: height,
        child: CustomPaint(painter: _RainPainter(values, highlightFrom)),
      ),
      const SizedBox(height: 4),
      Row(children: [Text(firstLabel, style: small), const Spacer(), Text(lastLabel, style: small)]),
    ]);
  }
}

class _RainPainter extends CustomPainter {
  _RainPainter(this.values, this.highlightFrom);
  final List<double> values;
  final int? highlightFrom;

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = math.max(10.0, values.fold(0.0, math.max));
    final n = values.length;
    final slot = size.width / n;
    final w = math.max(2.0, slot - 3);
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height),
        Paint()..color = AppColors.outline..strokeWidth = 1.5);
    for (var i = 0; i < n; i++) {
      final v = values[i];
      if (v <= 0) continue;
      final h = math.max(3.0, v / maxV * (size.height - 18));
      final hot = highlightFrom == null || i >= highlightFrom!;
      final r = RRect.fromRectAndCorners(
        Rect.fromLTWH(i * slot + (slot - w) / 2, size.height - h, w, h),
        topLeft: const Radius.circular(3),
        topRight: const Radius.circular(3),
      );
      canvas.drawRRect(r, Paint()..color = hot ? _rainColor : _rainSoft);
      if (v >= 5) {
        final tp = TextPainter(
          text: TextSpan(
              text: v.round().toString(),
              style: const TextStyle(fontFamily: kFont, fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.ink)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(i * slot + slot / 2 - tp.width / 2, size.height - h - tp.height - 1));
      }
    }
  }

  @override
  bool shouldRepaint(_RainPainter old) => old.values != values || old.highlightFrom != highlightFrom;
}

/// Linija toplotne sume kroz sezonu, sa oznakama početka faza.
class GddLine extends StatelessWidget {
  const GddLine({super.key, required this.values, this.marks = const [], this.height = 130});

  final List<double> values;

  /// (indeks dana, kratak naziv faze)
  final List<(int, String)> marks;
  final double height;

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: height, child: CustomPaint(painter: _GddPainter(values, marks), size: Size.infinite));
}

class _GddPainter extends CustomPainter {
  _GddPainter(this.values, this.marks);
  final List<double> values;
  final List<(int, String)> marks;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxV = math.max(1.0, values.last) * 1.08;
    const top = 6.0, bottom = 36.0;
    final h = size.height - top - bottom;
    Offset at(int i) => Offset(i / (values.length - 1) * size.width, top + h - values[i] / maxV * h);

    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      line.lineTo(at(i).dx, at(i).dy);
    }
    final area = Path.from(line)
      ..lineTo(size.width, top + h)
      ..lineTo(0, top + h)
      ..close();
    canvas.drawPath(area, Paint()..color = const Color(0xFFF6E2C4));
    canvas.drawLine(Offset(0, top + h), Offset(size.width, top + h),
        Paint()..color = AppColors.outline..strokeWidth = 1.5);

    var lastRight = -1e9;
    for (final (i, label) in marks) {
      if (i < 0 || i >= values.length) continue;
      final x = at(i).dx;
      canvas.drawLine(Offset(x, top), Offset(x, top + h), Paint()..color = AppColors.outline..strokeWidth = 1.5);
      final tp = TextPainter(
        text: TextSpan(
            text: label,
            style: const TextStyle(fontFamily: kFont, fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.muted)),
        textDirection: TextDirection.ltr,
      )..layout();
      final lx = (x - tp.width / 2).clamp(0.0, size.width - tp.width);
      // Bliske faze: drugi naziv ide u drugi red da se ne preklope.
      final dy = lx < lastRight + 4 ? tp.height : 0.0;
      tp.paint(canvas, Offset(lx, top + h + 4 + dy));
      if (dy == 0) lastRight = lx + tp.width;
    }

    canvas.drawPath(
        line,
        Paint()
          ..color = const Color(0xFFB8860B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round);
    canvas.drawCircle(at(values.length - 1), 5, Paint()..color = const Color(0xFFB8860B));
  }

  @override
  bool shouldRepaint(_GddPainter old) => old.values != values || old.marks != marks;
}

/// Traka 0–30+ mm sa pragovima 20 i 25 mm (kiša od prskanja).
class WashMeter extends StatelessWidget {
  const WashMeter({super.key, required this.mm, required this.warnMm, required this.washMm, this.maxMm = 35});

  final double mm;
  final double warnMm;
  final double washMm;
  final double maxMm;

  @override
  Widget build(BuildContext context) {
    final color = mm >= washMm
        ? AppColors.alarm
        : mm >= warnMm
            ? const Color(0xFFD08A00)
            : AppColors.primary;
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      double x(double v) => (v / maxMm).clamp(0.0, 1.0) * w;
      const small = TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w800);
      return SizedBox(
        height: 36,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Stack(children: [
                Container(color: AppColors.chip),
                Container(width: x(mm), color: color),
              ]),
            ),
          ),
          for (final t in [warnMm, washMm]) ...[
            Positioned(left: x(t) - 1, top: -3, width: 2, height: 22, child: Container(color: AppColors.ink)),
            Positioned(left: x(t) - 14, top: 21, width: 28, child: Text('${t.round()}', textAlign: TextAlign.center, style: small)),
          ],
        ]),
      );
    });
  }
}
