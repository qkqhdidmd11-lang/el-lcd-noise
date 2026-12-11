import 'package:flutter/material.dart';

/// 길면 흘러가는 전광판 텍스트.
class Marquee extends StatefulWidget {
  const Marquee({super.key, required this.text, required this.style});
  final String text;
  final TextStyle style;

  @override
  State<Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<Marquee> with SingleTickerProviderStateMixin {
  static const double _gap = 48;
  static const double _speed = 40; // px/s
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 10));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final tp = TextPainter(
        text: TextSpan(text: widget.text, style: widget.style),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final w = tp.width;
      tp.dispose();
      if (w <= box.maxWidth) {
        _c.stop();
        return Align(
          alignment: Alignment.centerLeft,
          child: Text(widget.text, style: widget.style, maxLines: 1),
        );
      }
      final dur = Duration(milliseconds: ((w + _gap) / _speed * 1000).round());
      if (_c.duration != dur) {
        _c.duration = dur;
        _c.repeat();
      } else if (!_c.isAnimating) {
        _c.repeat();
      }
      return ClipRect(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => OverflowBox(
            alignment: Alignment.centerLeft,
            minWidth: 0,
            maxWidth: double.infinity,
            child: Transform.translate(
              offset: Offset(-_c.value * (w + _gap), 0),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(widget.text, style: widget.style, softWrap: false),
                const SizedBox(width: _gap),
                Text(widget.text, style: widget.style, softWrap: false),
              ]),
            ),
          ),
        ),
      );
    });
  }
}
