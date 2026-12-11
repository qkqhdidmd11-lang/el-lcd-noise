import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio/mixer_engine.dart';
import 'audio/mixer_handler.dart';
import 'ui/player_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final engine = MixerEngine();
  await engine.init();
  await AudioService.init<MixerHandler>(
    builder: () => MixerHandler(engine),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'app.el_lcd_noise.audio',
      androidNotificationChannelName: 'EL Noise Player',
      androidStopForegroundOnPause: false, // 일시정지 중에도 수면 타이머가 살아 있게
    ),
  );
  runApp(App(engine: engine));
}

class App extends StatelessWidget {
  const App({super.key, required this.engine});
  final MixerEngine engine;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EL Noise',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFF4CC3E0)),
      home: PlayerScreen(engine: engine),
    );
  }
}
