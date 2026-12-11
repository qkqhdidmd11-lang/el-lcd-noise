import 'package:flutter/material.dart';

import '../audio/mixer_engine.dart';

/// 노이즈/자연음 전체 목록과 트랙별 볼륨. 새 SoundTrack 은 자동으로 여기에 나타난다.
class MixerScreen extends StatelessWidget {
  const MixerScreen({super.key, required this.engine});
  final MixerEngine engine;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MIXER')),
      body: AnimatedBuilder(
        animation: engine,
        builder: (context, _) {
          final groups = <String>{for (final t in engine.tracks) t.group};
          return ListView(padding: const EdgeInsets.all(16), children: [
            Text('동시에 최대 ${MixerEngine.maxActive}개까지 켤 수 있어요.',
                style: Theme.of(context).textTheme.bodySmall),
            for (final g in groups) ...[
              Padding(
                padding: const EdgeInsets.only(top: 20, bottom: 4),
                child: Text(g, style: Theme.of(context).textTheme.titleSmall),
              ),
              for (final t in engine.tracks.where((t) => t.group == g))
                Row(children: [
                  SizedBox(
                    width: 96,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.name),
                      if (t.credit != null)
                        Text(t.credit!, style: Theme.of(context).textTheme.labelSmall),
                    ]),
                  ),
                  Expanded(
                    child: Slider(
                      value: engine.volumeOf(t.id),
                      onChanged: (v) {
                        if (!engine.setVolume(t.id, v)) {
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(SnackBar(
                                content: Text('최대 ${MixerEngine.maxActive}개까지만 켤 수 있어요.')));
                        }
                      },
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text('${(engine.volumeOf(t.id) * 100).round()}%', textAlign: TextAlign.right),
                  ),
                ]),
            ],
          ]);
        },
      ),
    );
  }
}
