import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../audio/mixer_engine.dart';
import 'dot_eq.dart';
import 'marquee.dart';
import 'mixer_screen.dart';
import 'skin.dart';
import 'timer_sheet.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.engine});
  final MixerEngine engine;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> with SingleTickerProviderStateMixin {
  static const skin = LcdSkin.classicBlue;
  late final AnimationController _eq =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  bool _autoDim = true;
  bool _dim = false;
  Timer? _dimTimer;

  @override
  void initState() {
    super.initState();
    _wake(first: true);
  }

  @override
  void dispose() {
    _dimTimer?.cancel();
    _eq.dispose();
    super.dispose();
  }

  /// 야간 눈부심 방지: 처음 10초 뒤 어두워지고, 터치하면 5초만 밝아진다.
  void _wake({bool first = false}) {
    _dimTimer?.cancel();
    if (_dim) setState(() => _dim = false);
    if (_autoDim) {
      _dimTimer = Timer(Duration(seconds: first ? 10 : 5), () {
        if (mounted) setState(() => _dim = true);
      });
    }
  }

  String _fmt(Duration? d) {
    if (d == null) return '--:--';
    final s = (d.inMilliseconds / 1000).ceil();
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.engine;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _wake(),
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFC9D2D8), Color(0xFFAEB9C1)],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: AnimatedBuilder(
                    animation: e,
                    builder: (context, _) => Column(children: [
                      _lcd(e),
                      const Spacer(),
                      _playButton(e),
                      const Spacer(),
                      _keys(e),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String label, bool on) => Opacity(
        opacity: on ? 1 : 0.2,
        child: Container(
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          color: skin.ink,
          child: Text(label, style: GoogleFonts.dotGothic16(color: skin.el1, fontSize: 12)),
        ),
      );

  Widget _battery() => Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(border: Border.all(color: skin.ink)),
        child: Row(children: [
          for (var i = 0; i < 4; i++)
            Container(width: 5, height: 10, margin: const EdgeInsets.only(right: 1), color: skin.ink),
        ]),
      );

  Widget _lcd(MixerEngine e) {
    final top = e.active.isEmpty
        ? 0.0
        : e.active.map((t) => e.volumeOf(t.id)).reduce(math.max);
    final level = e.playing ? (0.35 + 0.65 * top) * e.master : 0.0;
    final overlay = e.poweredOff ? 0.94 : (_dim ? 0.7 : 0.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(children: [
        Container(
          height: 360,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [skin.el1, skin.el2],
            ),
            border: Border.all(color: const Color(0xFF2C363E), width: 4),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              _badge('LOOP', true),
              _badge('MIX', e.playing && e.active.length > 1),
              _badge('SLEEP', e.sleepActive),
              _badge('FADE', e.fading),
              const Spacer(),
              _battery(),
            ]),
            const SizedBox(height: 10),
            Text(e.poweredOff ? 'POWER OFF' : (e.playing ? 'PLAY' : 'PAUSE'), style: skin.dot(12)),
            const SizedBox(height: 8),
            Container(
              height: 28,
              decoration: BoxDecoration(
                border: Border.symmetric(horizontal: BorderSide(color: skin.ink, width: 2)),
              ),
              child: Marquee(text: e.poweredOff ? 'GOOD NIGHT' : e.title, style: skin.dot(18)),
            ),
            const SizedBox(height: 12),
            Expanded(child: CustomPaint(painter: DotEqPainter(_eq, level, skin.ink))),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Text('SLEEP ${_fmt(e.sleepRemaining)}', style: skin.dot(30, letterSpacing: 2)),
            ),
          ]),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: overlay,
              duration: const Duration(milliseconds: 600),
              child: const ColoredBox(color: Colors.black),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _playButton(MixerEngine e) => SizedBox(
        width: 96,
        height: 96,
        child: ElevatedButton(
          onPressed: () => e.playing ? e.pause() : e.play(),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2C363E),
            shape: const CircleBorder(),
            padding: EdgeInsets.zero,
            elevation: 4,
          ),
          child: Icon(e.playing ? Icons.pause : Icons.play_arrow, size: 48, color: skin.el1),
        ),
      );

  Widget _key(String label, VoidCallback onTap, {bool on = false}) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3A4650),
                foregroundColor: on ? skin.el1 : const Color(0xFFE8EEF2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: EdgeInsets.zero,
              ),
              child: Text(label, style: GoogleFonts.dotGothic16(fontSize: 13, letterSpacing: 1)),
            ),
          ),
        ),
      );

  Widget _keys(MixerEngine e) => Row(children: [
        _key('TIMER', () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => TimerSheet(engine: e),
            ), on: e.sleepActive),
        _key('MIXER', () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => MixerScreen(engine: e)),
            )),
        _key('SKIN', () => ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(const SnackBar(content: Text('스킨 보관함은 다음 단계에서 만들어요.')))),
        _key('LIGHT', () {
          setState(() => _autoDim = !_autoDim);
          _wake();
        }, on: _autoDim),
      ]);
}
