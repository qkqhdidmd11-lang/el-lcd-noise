import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import 'noise_synth.dart';

/// 믹서에 꽂히는 소리 한 개. 새 소리를 추가하려면 이 클래스를 구현하거나
/// assets/sounds/manifest.json 에 항목을 한 줄 추가하면 된다.
abstract class SoundTrack {
  const SoundTrack();
  String get id;
  String get name; // LCD 표시명 (짧은 영문 대문자)
  String get group; // 'NOISE' | 'NATURE'
  String? get credit => null; // 라이선스/출처 표기용
  double get defaultVolume => 0;

  /// 루프 재생할 오디오 소스를 만든다. (믹서는 이 한 가지만 안다)
  Future<AudioSource> buildSource();
}

/// 코드로 합성하는 소리 (노이즈 3종 + 임시 자연음).
class GeneratedTrack extends SoundTrack {
  const GeneratedTrack(this.kind, this.name, this.group, {this.defaultVolume = 0});
  final SynthKind kind;
  @override
  final String name;
  @override
  final String group;
  @override
  final double defaultVolume;

  @override
  String get id => kind.name;

  @override
  Future<AudioSource> buildSource() async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/synth_${kind.name}_v1.wav');
    if (!await f.exists()) {
      await f.writeAsBytes(NoiseSynth.wav(kind), flush: true);
    }
    return AudioSource.file(f.path);
  }
}

/// 앱에 넣은 음원 파일(CC0 등). 파일은 심리스 루프용으로 편집해서 넣는다.
class AssetTrack extends SoundTrack {
  const AssetTrack({required this.id, required this.name, required this.asset, this.credit});
  @override
  final String id;
  @override
  final String name;
  final String asset;
  @override
  final String? credit;

  @override
  String get group => 'NATURE';

  @override
  Future<AudioSource> buildSource() async => AudioSource.asset(asset);
}

class SoundRegistry {
  static Future<List<SoundTrack>> load() async {
    final tracks = <SoundTrack>[
      const GeneratedTrack(SynthKind.white, 'WHITE', 'NOISE', defaultVolume: 0.2),
      const GeneratedTrack(SynthKind.pink, 'PINK', 'NOISE', defaultVolume: 0.6),
      const GeneratedTrack(SynthKind.brown, 'BROWN', 'NOISE', defaultVolume: 0.5),
      // 아래 3개는 실제 녹음이 들어가기 전 임시 합성음이다.
      const GeneratedTrack(SynthKind.rain, 'RAIN', 'NATURE'),
      const GeneratedTrack(SynthKind.fire, 'FIRE', 'NATURE'),
      const GeneratedTrack(SynthKind.country, 'COUNTRY', 'NATURE'),
    ];
    try {
      final raw = await rootBundle.loadString('assets/sounds/manifest.json');
      for (final e in jsonDecode(raw) as List) {
        final m = e as Map<String, dynamic>;
        tracks.add(AssetTrack(
          id: m['id'] as String,
          name: (m['name'] as String).toUpperCase(),
          asset: m['asset'] as String,
          credit: m['credit'] as String?,
        ));
      }
    } catch (_) {
      // manifest 가 없거나 비어 있으면 내장 소리만 사용한다.
    }
    return tracks;
  }
}
