// Yfee Duel — тесты боевого ядра и сохранений. Разработчик: @yfeeeee
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:yfee_duel/game/engine.dart';
import 'package:yfee_duel/game/models.dart';

Fight mk({Save? s, int opp = 0, int seed = 1}) =>
    Fight.start(s ?? Save(), opponents[opp], rng: Random(seed));

/// Прогнать фазу вступления.
void skipIntro(Fight f) {
  for (var k = 0; k < 400 && f.phase == Phase.intro; k++) {
    f.update(0.016, Input());
  }
}

void run(Fight f, int frames, [Input? i]) {
  for (var k = 0; k < frames; k++) {
    f.update(0.016, i ?? Input());
  }
}

void main() {
  test('удар в упор снижает здоровье врага', () {
    final f = mk();
    skipIntro(f);
    f.enemy.x = f.player.x + 50;
    f.update(0.016, Input()..attack = Act.weapon);
    run(f, 60);
    expect(f.enemy.hp, lessThan(f.enemy.maxHp));
  });

  test('блок режет урон, парирование отменяет его', () {
    final f = mk();
    skipIntro(f);
    f.player.x = 300;
    f.enemy.x = 350;
    // сразу ставим блок и ждём удара: в первые 0.18 с это парирование
    f.enemy.act = Act.weapon;
    f.enemy.attackTotal = 0.4;
    f.enemy.attackT = 0.15;
    final before = f.player.hp;
    final i = Input()..block = true;
    run(f, 12, i);
    expect(f.player.hp, before);
  });

  test('магия тратит энергию и создаёт снаряд', () {
    final s = Save()..owned.add('fire')..magic = 'fire';
    final f = mk(s: s);
    skipIntro(f);
    f.update(0.016, Input()..attack = Act.magic);
    run(f, 20);
    expect(f.player.energy, lessThan(100));
    expect(f.projectiles.isNotEmpty || f.enemy.hp < f.enemy.maxHp, true);
  });

  test('уклонение даёт неуязвимость', () {
    final f = mk();
    skipIntro(f);
    f.player.x = 300;
    f.enemy.x = 350;
    f.update(0.016, Input()..attack = Act.dodge);
    expect(f.player.invT, greaterThan(0));
  });

  test('супер-удар требует полной ярости', () {
    final f = mk();
    skipIntro(f);
    f.update(0.016, Input()..attack = Act.special);
    expect(f.player.act, isNot(Act.special));
    f.player.rage = 100;
    f.update(0.016, Input()..attack = Act.special);
    expect(f.player.act, Act.special);
    expect(f.player.rage, lessThan(1));
  });

  test('раунды: нокаут -> следующий раунд -> победа в матче', () {
    final f = mk();
    skipIntro(f);
    f.enemy.hp = 0;
    run(f, 20);
    expect(f.phase, Phase.roundEnd);
    expect(f.pWins, 1);
    run(f, 400);
    expect(f.round, 2);
    skipIntro(f);
    f.enemy.hp = 0;
    run(f, 400);
    expect(f.playerWon, true);
    expect(f.starsEarned(), greaterThanOrEqualTo(2));
  });

  test('таймер раунда: больше здоровья — победа', () {
    final f = mk();
    skipIntro(f);
    f.enemy.hp = 10;
    f.roundTime = 0.01;
    run(f, 5);
    expect(f.roundWinnerIsPlayer, true);
  });

  test('все противники проходят полный бой без сбоев', () {
    for (var n = 0; n < opponents.length; n++) {
      final f = mk(opp: n, seed: n);
      for (var k = 0; k < 20000 && f.playerWon == null; k++) {
        f.update(0.016, Input());
      }
      expect(f.player.hp.isFinite && f.enemy.hp.isFinite, true, reason: opponents[n].name);
      expect(f.playerWon, isNotNull, reason: 'бой должен завершиться: ${opponents[n].name}');
    }
  });

  test('арена: противники растут и каждый 5-й — босс', () {
    expect(arenaOpponent(5).boss, true);
    expect(arenaOpponent(4).boss, false);
    expect(arenaOpponent(20).hp, greaterThan(arenaOpponent(2).hp));
    final f = Fight.start(Save(), arenaOpponent(7), winsNeeded: 1, startHpFrac: 0.5);
    expect(f.player.hp, closeTo(f.player.maxHp * 0.5, 0.001));
  });

  test('дуэль вдвоём создаётся без ИИ', () {
    final f = Fight.versus();
    skipIntro(f);
    f.update(0.016, Input(), Input()..attack = Act.punch);
    expect(f.enemy.act, Act.punch);
  });

  test('сохранение: битые данные не ломают игру', () {
    expect(Save.decode('мусор').coins, 0);
    expect(Save.decode(null).coins, 0);
    final s = Save(coins: 50, defeated: 99, weapon: 'nonexistent', difficulty: 9);
    final r = Save.decode(s.encode());
    expect(r.coins, 50);
    expect(r.defeated, opponents.length);
    expect(r.weapon, 'fists');
    expect(r.difficulty, 2);
    expect(r.stars.length, opponents.length);
  });

  test('ежедневная награда: раз в день, серия растёт', () {
    final s = Save();
    final d1 = DateTime(2026, 12, 13, 10);
    expect(s.claimDaily(d1), 100);
    expect(s.claimDaily(d1), 0);
    expect(s.claimDaily(d1.add(const Duration(days: 1))), 200);
    expect(s.claimDaily(d1.add(const Duration(days: 5))), 100);
  });

  test('достижения выдаются один раз', () {
    final s = Save(wins: 1);
    final a = claimAchievements(s);
    expect(a.any((x) => x.id == 'first'), true);
    expect(claimAchievements(s), isEmpty);
  });

  test('каталог без дубликатов', () {
    for (final ids in [
      weapons.map((e) => e.id), armors.map((e) => e.id),
      magics.map((e) => e.id), amulets.map((e) => e.id),
      achievements.map((e) => e.id),
    ]) {
      expect(ids.toSet().length, ids.length);
    }
    expect(opponents.length, 20);
  });
}
