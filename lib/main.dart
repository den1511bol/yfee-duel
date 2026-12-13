// Yfee Duel — точка входа. Разработчик: @yfeeeee
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio.dart';
import 'game/models.dart';
import 'ui/common.dart';
import 'ui/screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final prefs = await SharedPreferences.getInstance();
  final game = Game(prefs, Save.decode(prefs.getString(kSaveKey)));
  runApp(YfeeDuelApp(game: game));
  // звук грузим уже после старта, чтобы не задерживать запуск
  Sfx.init().then((_) => Sfx.startMusic());
}

class YfeeDuelApp extends StatelessWidget {
  final Game game;
  const YfeeDuelApp({super.key, required this.game});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Yfee Duel',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true).copyWith(
          colorScheme: ColorScheme.fromSeed(seedColor: ember, brightness: Brightness.dark),
          scaffoldBackgroundColor: const Color(0xFF0A0610),
          filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(foregroundColor: Colors.white)),
        ),
        home: MenuScreen(game: game),
      );
}
