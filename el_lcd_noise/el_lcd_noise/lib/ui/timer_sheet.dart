import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../audio/mixer_engine.dart';

/// 수면 타이머: 프리셋 / 직접 입력(1~600분) / 페이드아웃 길이.
/// 타이머가 끝나면 엔진이 페이드아웃 후 소리를 끄고 앱을 종료한다.
class TimerSheet extends StatefulWidget {
  const TimerSheet({super.key, required this.engine});
  final MixerEngine engine;

  @override
  State<TimerSheet> createState() => _TimerSheetState();
}

class _TimerSheetState extends State<TimerSheet> {
  final _ctrl = TextEditingController(text: '45');
  String? _err;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _start(Duration d) {
    widget.engine.startSleep(d);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.engine;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: AnimatedBuilder(
        animation: e,
        builder: (context, _) => SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('수면 타이머', style: text.titleMedium),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in [15, 30, 60, 90])
                  ActionChip(label: Text('$m분'), onPressed: () => _start(Duration(minutes: m))),
                if (kDebugMode)
                  ActionChip(
                    label: const Text('TEST 70초'),
                    onPressed: () => _start(const Duration(seconds: 70)),
                  ),
                ActionChip(
                  label: const Text('끄기'),
                  onPressed: () {
                    e.cancelSleep();
                    Navigator.of(context).pop();
                  },
                ),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: '직접 입력 (분, 1~600)',
                      errorText: _err,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: () {
                    final m = int.tryParse(_ctrl.text);
                    if (m == null || m < 1 || m > 600) {
                      setState(() => _err = '1~600 사이로 입력하세요');
                      return;
                    }
                    _start(Duration(minutes: m));
                  },
                  child: const Text('시작'),
                ),
              ]),
              const SizedBox(height: 20),
              Text('페이드아웃 길이', style: text.titleMedium),
              const SizedBox(height: 4),
              Text('타이머 종료 전 이 시간 동안 소리가 서서히 줄어요. 타이머보다 길면 전체에 걸쳐 줄어요.',
                  style: text.bodySmall),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final m in [1, 3, 5, 10, 30])
                  ChoiceChip(
                    label: Text('$m분'),
                    selected: e.fadeLength.inMinutes == m,
                    onSelected: (_) => e.setFadeLength(Duration(minutes: m)),
                  ),
              ]),
              const SizedBox(height: 12),
              Text('타이머가 끝나면 소리를 끈 뒤 앱이 자동으로 종료돼요. (iOS는 화면만 POWER OFF)',
                  style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
