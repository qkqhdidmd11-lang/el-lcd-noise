import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'sound_track.dart';

/// 다중 트랙 믹서 + 수면 타이머. UI 와 백그라운드 서비스가 같은 인스턴스를 쓴다.
class MixerEngine extends ChangeNotifier {
  static const int maxActive = 4; // 동시에 켤 수 있는 트랙 수
  static const Duration _tickEvery = Duration(milliseconds: 250);

  late final List<SoundTrack> tracks;
  final Map<String, double> _vol = {};
  final Map<String, AudioPlayer> _players = {};
  final Map<String, Future<void>> _loading = {};

  bool playing = false;
  bool poweredOff = false;
  double master = 1; // 페이드아웃용 마스터 배율

  Duration fadeLength = const Duration(minutes: 1);
  DateTime? _sleepEnd;
  Duration _sleepTotal = Duration.zero;
  Timer? _ticker;

  /// 수면 타이머가 끝나 소리를 모두 끈 뒤 호출된다. (앱 종료 등)
  Future<void> Function()? onSleepFinished;

  AudioSession? _session;
  bool _resumeAfterInterruption = false;

  Future<void> init() async {
    tracks = await SoundRegistry.load();
    for (final t in tracks) {
      _vol[t.id] = t.defaultVolume;
    }
    final s = await AudioSession.instance;
    _session = s;
    await s.configure(const AudioSessionConfiguration.music());
    s.interruptionEventStream.listen((ev) {
      if (ev.begin) {
        if (ev.type != AudioInterruptionType.duck && playing) {
          _resumeAfterInterruption = true;
          pause();
        }
      } else if (_resumeAfterInterruption) {
        _resumeAfterInterruption = false;
        play();
      }
    });
    s.becomingNoisyEventStream.listen((_) => pause());
  }

  // ---- 상태 조회 ----
  double volumeOf(String id) => _vol[id] ?? 0;
  List<SoundTrack> get active => tracks.where((t) => volumeOf(t.id) > 0).toList();

  String get title {
    final a = active;
    if (a.isEmpty) return 'NO SIGNAL';
    return a.map((t) => '${t.name} ${(volumeOf(t.id) * 100).round()}%').join(' + ');
  }

  bool get sleepActive => _sleepEnd != null;

  Duration? get sleepRemaining {
    final end = _sleepEnd;
    if (end == null) return null;
    final r = end.difference(DateTime.now());
    return r.isNegative ? Duration.zero : r;
  }

  Duration get effectiveFade => fadeLength < _sleepTotal ? fadeLength : _sleepTotal;
  bool get fading => sleepActive && sleepRemaining! < effectiveFade;

  // ---- 믹싱 ----
  /// 볼륨 0~1. 4개 초과로 켜려 하면 false.
  bool setVolume(String id, double v) {
    if (volumeOf(id) == 0 && v > 0 && active.length >= maxActive) return false;
    _vol[id] = v.clamp(0.0, 1.0);
    _syncPlayer(tracks.firstWhere((t) => t.id == id));
    notifyListeners();
    return true;
  }

  double _gain(double v) => v * v * 0.6 * master;

  void _applyGains() {
    for (final t in tracks) {
      _players[t.id]?.setVolume(_gain(volumeOf(t.id)));
    }
  }

  Future<void> _ensure(SoundTrack t) => _loading[t.id] ??= () async {
        try {
          final p = AudioPlayer(
            handleInterruptions: false, // 인터럽션은 엔진이 한 번만 처리
            handleAudioSessionActivation: false,
          );
          await p.setAudioSource(await t.buildSource());
          await p.setLoopMode(LoopMode.one);
          _players[t.id] = p;
        } catch (_) {
          _loading.remove(t.id);
          rethrow;
        }
      }();

  void _syncPlayer(SoundTrack t) {
    final v = volumeOf(t.id);
    final p = _players[t.id];
    if (v == 0) {
      p?.pause();
      return;
    }
    if (!playing) return;
    _ensure(t).then((_) {
      final pl = _players[t.id];
      if (pl == null) return;
      pl.setVolume(_gain(volumeOf(t.id)));
      if (playing && volumeOf(t.id) > 0 && !pl.playing) unawaited(pl.play());
    }).catchError((_) {});
  }

  // ---- 재생 ----
  Future<void> play() async {
    if (playing) return;
    poweredOff = false;
    playing = true;
    notifyListeners();
    await _session?.setActive(true);
    for (final t in active) {
      _syncPlayer(t);
    }
  }

  Future<void> pause() async {
    if (!playing) return;
    playing = false;
    for (final p in _players.values) {
      p.pause();
    }
    notifyListeners();
  }

  Future<void> stopAll() async {
    playing = false;
    final ps = _players.values.toList();
    _players.clear();
    _loading.clear();
    for (final p in ps) {
      await p.dispose();
    }
    notifyListeners();
  }

  // ---- 수면 타이머 ----
  void setFadeLength(Duration d) {
    fadeLength = d;
    notifyListeners();
  }

  Future<void> startSleep(Duration d) async {
    _sleepTotal = d;
    _sleepEnd = DateTime.now().add(d);
    master = 1;
    _applyGains();
    _ticker?.cancel();
    _ticker = Timer.periodic(_tickEvery, (_) => _tick());
    notifyListeners();
    await play();
  }

  void cancelSleep() {
    _ticker?.cancel();
    _sleepEnd = null;
    master = 1;
    _applyGains();
    notifyListeners();
  }

  void _tick() {
    final end = _sleepEnd;
    if (end == null) return;
    final rem = end.difference(DateTime.now());
    if (rem <= Duration.zero) {
      _finish();
      return;
    }
    final f = effectiveFade;
    master = rem < f ? rem.inMilliseconds / f.inMilliseconds : 1.0;
    _applyGains();
    notifyListeners();
  }

  Future<void> _finish() async {
    _ticker?.cancel();
    _sleepEnd = null;
    await stopAll();
    master = 1;
    poweredOff = true;
    notifyListeners();
    await onSleepFinished?.call();
  }
}
