import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// LCD 스킨. 잠금 스킨(Amber, OLED Night, Retro Green)은 여기에 항목만 추가하면 된다.
class LcdSkin {
  const LcdSkin({required this.el1, required this.el2, required this.ink});
  final Color el1;
  final Color el2;
  final Color ink;

  static const classicBlue = LcdSkin(
    el1: Color(0xFF7CE8FF),
    el2: Color(0xFF4CC3E0),
    ink: Color(0xFF0B1F2A),
  );

  TextStyle dot(double size, {double? letterSpacing}) =>
      GoogleFonts.dotGothic16(color: ink, fontSize: size, letterSpacing: letterSpacing);
}
