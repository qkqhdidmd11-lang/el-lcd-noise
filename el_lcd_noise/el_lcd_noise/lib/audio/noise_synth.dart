import 'dart:math' as math;
import 'dart:typed_data';

enum SynthKind { white, pink, brown, rain, fire, country }

/// 코드로 심리스 루프 WAV(모노 16bit)를 합성한다. 외부 음원 파일이 필요 없다.
class NoiseSynth {
  static const int sampleRate = 44100;
  static const int seconds = 8;
  static const int _fade = 2400; // 루프 이음새 크로스페이드 샘플 수

  static Uint8List wav(SynthKind kind) {
    final n = sampleRate * seconds;
    final d = _render(kind, n + _fade);
    final out = Float64List(n);
    for (var i = 0; i < n; i++) {
      out[i] = d[i];
    }
    // 끝부분(원래 이어지는 구간)을 처음에 섞어서 반복 시 '틱' 소리를 없앤다.
    for (var i = 0; i < _fade; i++) {
      final k = i / _fade;
      out[i] = d[i] * k + d[n + i] * (1 - k);
    }
    var peak = 1e-9;
    for (final v in out) {
      if (v.abs() > peak) peak = v.abs();
    }
    final scale = 0.8 / peak; // 트랙 간 기본 음량 맞춤
    final pcm = Int16List(n);
    for (var i = 0; i < n; i++) {
      pcm[i] = math.max(-32768, math.min(32767, (out[i] * scale * 32767).round()));
    }
    return _toWav(pcm);
  }

  static Float64List _render(SynthKind kind, int total) {
    final rnd = math.Random(kind.index + 11);
    final d = Float64List(total);
    double b0 = 0, b1 = 0, b2 = 0, b3 = 0, b4 = 0, b5 = 0, b6 = 0;
    double lp = 0, br = 0, env = 0;
    for (var i = 0; i < total; i++) {
      final w = rnd.nextDouble() * 2 - 1;
      final t = i / sampleRate;
      double s;
      if (kind == SynthKind.white) {
        s = w * 0.5;
      } else if (kind == SynthKind.pink) {
        b0 = 0.99886 * b0 + w * 0.0555179;
        b1 = 0.99332 * b1 + w * 0.0750759;
        b2 = 0.96900 * b2 + w * 0.1538520;
        b3 = 0.86650 * b3 + w * 0.3104856;
        b4 = 0.55000 * b4 + w * 0.5329522;
        b5 = -0.7616 * b5 - w * 0.0168980;
        s = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.11;
        b6 = w * 0.115926;
      } else if (kind == SynthKind.brown) {
        br = (br + 0.02 * w) / 1.02;
        s = br * 3.5;
      } else if (kind == SynthKind.rain) {
        lp += (w - lp) * 0.25;
        s = (w - lp) * 0.35;
        if (rnd.nextDouble() < 0.0006) env = 1;
        s += math.sin(i * 0.9) * env * 0.25;
        env *= 0.995;
      } else if (kind == SynthKind.fire) {
        br = (br + 0.02 * w) / 1.02;
        s = br * 1.6;
        if (rnd.nextDouble() < 0.0008) env = rnd.nextDouble();
        s += w * env * 0.5;
        env *= 0.99;
      } else {
        br = (br + 0.02 * w) / 1.02;
        final g = ((t * 3) % 1 < 0.6 ? 1.0 : 0.0) * ((t * 28) % 1 < 0.5 ? 1.0 : 0.0);
        env += (g - env) * 0.05;
        s = math.sin(2 * math.pi * 4300 * t) * env * 0.1 + br * 0.6;
      }
      d[i] = s;
    }
    return d;
  }

  static Uint8List _toWav(Int16List pcm) {
    final dataLen = pcm.length * 2;
    final b = ByteData(44 + dataLen);
    void str(int o, String s) {
      for (var i = 0; i < s.length; i++) {
        b.setUint8(o + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    b.setUint32(4, 36 + dataLen, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    b.setUint32(16, 16, Endian.little);
    b.setUint16(20, 1, Endian.little); // PCM
    b.setUint16(22, 1, Endian.little); // mono
    b.setUint32(24, sampleRate, Endian.little);
    b.setUint32(28, sampleRate * 2, Endian.little);
    b.setUint16(32, 2, Endian.little);
    b.setUint16(34, 16, Endian.little);
    str(36, 'data');
    b.setUint32(40, dataLen, Endian.little);
    for (var i = 0; i < pcm.length; i++) {
      b.setInt16(44 + i * 2, pcm[i], Endian.little);
    }
    return b.buffer.asUint8List();
  }
}
