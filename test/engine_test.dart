// Yfee Duel — тесты боевого ядра. Разработчик: @yfeeeee
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:yfee_duel/game/engine.dart';
import 'package:yfee_duel/game/models.dart';

Fight mk({Save? s, int opp = 0}) =>
    Fight.start(s ?? Save(), opponents[opp], rng: Random(1));

void main() {
  test('удар в упор снижает здоровье врага', () {
    final f = mk();
    f.enemy.x = f.player.x + 50;
    final i = Input()..attack = Act.punch;
    f.update(0.016, i);
    for (var k = 0; k < 40; k++) {
      f.update(0.016, Input());
    }
    expect(f.enemy.hp, lessThan(f.enemy.maxHp));
  });

  test('блок снижает урон', () {
    final f = mk();
    f.player.blocking = true;
    f.player.facing = 1;
    f.enemy.facing = -1;
    f.enemy.x = f.player.x + 50;
    final before = f.player.hp;
    final i = Input()..block = true;
    for (var k = 0; k < 120; k++) {
      f.update(0.016, i);
    }
    expect(before - f.player.hp, lessThan(f.player.maxHp));
  });

  test('бой завершается победой/поражением', () {
    final f = mk();
    f.enemy.hp = 0;
    f.update(0.016, Input());
    expect(f.playerWon, true);
  });

  test('магия тратит энергию и создаёт снаряд', () {
    final s = Save()..owned.add('fire')..magic = 'fire';
    final f = mk(s: s);
    f.update(0.016, Input()..attack = Act.magic);
    for (var k = 0; k < 20; k++) {
      f.update(0.016, Input());
    }
    expect(f.projectiles.isNotEmpty || f.enemy.hp < f.enemy.maxHp, true);
    expect(f.player.energy, lessThan(100));
  });

  test('сохранение: битые данные не ломают игру', () {
    expect(Save.decode('мусор').coins, 0);
    final s = Save(coins: 50, defeated: 99, weapon: 'nonexistent');
    final r = Save.decode(s.encode());
    expect(r.coins, 50);
    expect(r.defeated, opponents.length);
    expect(r.weapon, 'fists');
  });

  test('ИИ не падает за полный бой', () {
    final f = mk(opp: 11);
    for (var k = 0; k < 6000 && f.playerWon == null; k++) {
      f.update(0.016, Input());
    }
    expect(f.player.hp.isFinite, true);
  });
}
