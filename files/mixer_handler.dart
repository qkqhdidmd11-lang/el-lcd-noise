import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';

import 'mixer_engine.dart';

/// 잠금화면/알림창 미디어 컨트롤과 백그라운드 재생(포그라운드 서비스) 연결부.
class MixerHandler extends BaseAudioHandler {
  MixerHandler(this.engine) {
    engine.addListener(_sync);
    engine.onSleepFinished = _quitApp;
    _sync();
  }

  final MixerEngine engine;
  String _key = '';

  void _sync() {
    final key = '${engine.playing}|${engine.title}|${engine.poweredOff}';
    if (key == _key) return; // 타이머 틱마다 알림이 갱신되지 않게
    _key = key;
    mediaItem.add(MediaItem(id: 'mix', title: engine.title, album: 'EL Noise'));
    playbackState.add(PlaybackState(
      controls: [
        engine.playing ? MediaControl.pause : MediaControl.play,
        MediaControl.stop,
      ],
      systemActions: const {MediaAction.play, MediaAction.pause, MediaAction.stop},
      androidCompactActionIndices: const [0, 1],
      processingState:
          engine.poweredOff ? AudioProcessingState.idle : AudioProcessingState.ready,
      playing: engine.playing,
    ));
  }

  @override
  Future<void> play() => engine.play();

  @override
  Future<void> pause() => engine.pause();

  @override
  Future<void> stop() async {
    engine.cancelSleep();
    await engine.stopAll();
    playbackState.add(playbackState.value.copyWith(
      processingState: AudioProcessingState.idle,
      playing: false,
    ));
    await super.stop();
  }

  /// 수면 타이머 종료 후 앱 끄기. iOS 는 앱이 스스로 종료할 수 없어서
  /// 소리/서비스만 완전히 끄고 POWER OFF 화면을 남긴다.
  Future<void> _quitApp() async {
    await stop();
    if (Platform.isAndroid) {
      await SystemNavigator.pop();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      exit(0); // 앱이 백그라운드에 있을 때도 프로세스까지 확실히 종료
    }
  }
}
