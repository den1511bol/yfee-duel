// Yfee Duel — смоук-тест всех экранов на разных размерах. Разработчик: @yfeeeee
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yfee_duel/game/models.dart';
import 'package:yfee_duel/ui/common.dart';
import 'package:yfee_duel/ui/fight_screen.dart';
import 'package:yfee_duel/ui/screens.dart';

void main() {
  for (final size in const [Size(800, 360), Size(640, 320), Size(932, 430)]) {
    testWidgets('экраны без исключений ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final game = Game(prefs, Save(coins: 99999, defeated: 7, wins: 12, parries: 11));
      await tester.binding.setSurfaceSize(size);
      Future<void> open(Widget w, {int frames = 5, Future<void> Function()? extra}) async {
        await tester.pumpWidget(MaterialApp(home: w));
        for (var i = 0; i < frames; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        if (extra != null) await extra();
        expect(tester.takeException(), isNull, reason: w.runtimeType.toString());
      }

      await open(MenuScreen(game: game));
      await open(CampaignScreen(game: game));
      await open(ShopScreen(game: game), extra: () async {
        for (final t in ['Броня', 'Магия', 'Амулеты', 'Прокачка', 'Оружие']) {
          await tester.tap(find.text(t));
          await tester.pump(const Duration(milliseconds: 400));
        }
      });
      await open(AchievementsScreen(game: game));
      await open(SettingsScreen(game: game));
      await open(const HowToScreen());
      await open(FightScreen(game: game, mode: Mode.versus), frames: 150);
      await open(FightScreen(game: game, mode: Mode.arena), frames: 150);
    });
  }
}
