import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 도트 이퀄라이저. 재생 중일 때만 움직이고, 높이는 켜진 트랙의 볼륨과
/// 페이드아웃(master)에 따라 달라진다. (실제 주파수 분석이 아닌 연출용)
class DotEqPainter extends CustomPainter {
  DotEqPainter(this.t, this.level, this.color) : super(repaint: t);
  final Animation<double> t; // 0..1 반복
  final double level; // 0..1
  final Color color;

  static const int bars = 14;
  static const double seg = 5, gap = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final barW = size.width / bars;
    final maxSegs = (size.height / (seg + gap)).floor();
    for (var i = 0; i < bars; i++) {
      final w = 0.35 + 0.65 * math.sin(t.value * 2 * math.pi * (3 + i % 4) + i * 1.7).abs();
      final n = level <= 0 ? 1 : math.max(1, (maxSegs * level * w).round());
      for (var j = 0; j < n; j++) {
        final y = size.height - (j + 1) * (seg + gap) + gap;
        canvas.drawRect(Rect.fromLTWH(i * barW, y, barW - 4, seg), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DotEqPainter old) => old.level != level || old.color != color;
}
