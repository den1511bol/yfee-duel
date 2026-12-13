// Yfee Duel — смоук-тест экрана боя: нет исключений в отрисовке и логике. @yfeeeee
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yfee_duel/game/models.dart';
import 'package:yfee_duel/ui/common.dart';
import 'package:yfee_duel/ui/fight_screen.dart';

void main() {
  for (final mode in Mode.values) {
    testWidgets('бой в режиме ${mode.name} идёт без исключений', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final game = Game(prefs, Save(weapon: 'katana', magic: 'fire', owned: {'fists', 'rags', 'none', 'katana', 'fire'}));
      await tester.binding.setSurfaceSize(const Size(800, 360));
      await tester.pumpWidget(MaterialApp(home: FightScreen(game: game, mode: mode, index: 0)));
      for (var i = 0; i < 400; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (i % 40 == 5) {
          // нажимаем кнопку оружия (правый нижний угол)
          final g = await tester.startGesture(const Offset(745, 322));
          await tester.pump(const Duration(milliseconds: 30));
          await g.up();
        }
      }
      expect(tester.takeException(), isNull);
      expect(find.byType(FightScreen), findsOneWidget);
    });
  }
}
