// Yfee Duel — боевое ядро (чистый Dart, без UI). Разработчик: @yfeeeee
import 'dart:math';
import 'models.dart';

enum Act { none, punch, kick, weapon, magic, special, dodge }

enum Phase { intro, fight, roundEnd, matchEnd }

const worldW = 800.0;
const gravity = 1700.0;
const jumpSpeed = 620.0;

// Виды событий для звука/вибрации
const evHit = 0, evBlock = 1, evParry = 2, evCrit = 3, evDodge = 4, evSpecial = 5, evMagic = 6, evSwing = 7, evJump = 8;

class Input {
  double move = 0; // -1..1
  bool jump = false, block = false;
  Act attack = Act.none;
}

class Projectile {
  double x, y, vx, vy, life;
  final double dmg;
  final int color;
  final bool fromPlayer;
  final MagicFx fx;
  Projectile(this.x, this.y, this.vx, this.vy, this.dmg, this.color, this.fromPlayer, this.fx)
      : life = 2.0;
}

class Particle {
  double x, y, vx, vy, life, size, grav;
  final double maxLife;
  final int color;
  Particle(this.x, this.y, this.vx, this.vy, this.life, this.size, this.color, this.grav)
      : maxLife = life;
}

class Floater {
  double x, y, life;
  final String text;
  final int color;
  final bool big;
  Floater(this.x, this.y, this.text, this.color, this.big) : life = 0.9;
}

class FightEvent {
  final int kind;
  final bool onPlayer;
  FightEvent(this.kind, this.onPlayer);
}

class Fighter {
  double x, y = 0, vx = 0, vy = 0;
  int facing;
  double hp, maxHp, energy = 100, rage = 0;
  final double baseSpeed, dmgMul, defense, critBonus, lifesteal, rageBonus, energyRegen;
  final Weapon weapon;
  final Magic magic;
  Act act = Act.none;
  double attackT = 0, attackTotal = 0;
  bool hitDone = false;
  int chain = 0;
  double chainT = 0;
  Act buffer = Act.none;
  double bufferT = 0;
  double hurtT = 0, stunT = 0, recoverT = 0, invT = 0, dodgeCd = 0, blockT = 0;
  double burnT = 0, burnDps = 0, slowT = 0, dodgeDir = 0;
  bool blocking = false;
  double walkPhase = 0;
  int combo = 0;
  double comboT = 0;
  bool heavyHit = false;

  Fighter(this.x, this.facing,
      {required this.maxHp,
      required double speed,
      required this.dmgMul,
      required this.defense,
      required this.weapon,
      required this.magic,
      this.critBonus = 0,
      this.lifesteal = 0,
      this.rageBonus = 0,
      this.energyRegen = 9})
      : baseSpeed = speed,
        hp = maxHp;

  double get speed => baseSpeed * (slowT > 0 ? 0.5 : 1.0);
  bool get alive => hp > 0;
  bool get attacking => act != Act.none;
  bool get airborne => y > 0;
  double get attackProgress => attackTotal <= 0 ? 0 : (attackT / attackTotal).clamp(0.0, 1.0);

  ({double dmg, double reach, double at, double total}) moveStats(Act a) {
    switch (a) {
      case Act.punch:
        if (chain >= 2) return (dmg: 11, reach: 78, at: 0.45, total: 0.42);
        return (dmg: chain == 1 ? 7 : 6, reach: 62, at: 0.35, total: 0.26);
      case Act.kick:
        return (dmg: 10, reach: 82, at: 0.45, total: 0.45);
      case Act.weapon:
        return (dmg: weapon.dmg, reach: weapon.reach, at: 0.45, total: weapon.total);
      case Act.special:
        return (dmg: 60, reach: 190, at: 0.5, total: 0.9);
      default:
        return (dmg: 0, reach: 0, at: 1, total: 0.5);
    }
  }
}

class Fight {
  final Fighter player, enemy;
  final List<Projectile> projectiles = [];
  final List<Particle> particles = [];
  final List<Floater> floaters = [];
  final List<FightEvent> events = []; // очищается каждый кадр
  final Opponent opp;
  final Random rng;
  final AI? ai;
  final int winsNeeded;
  final bool versus;
  final double roundLength;

  Phase phase = Phase.intro;
  double phaseT = 1.8;
  int round = 1, pWins = 0, eWins = 0;
  double roundTime;
  double elapsed = 0;
  double hitStop = 0, shake = 0, timeScale = 1;
  bool? roundWinnerIsPlayer;
  bool? playerWon; // null — матч идёт
  // статистика матча
  double dealt = 0, took = 0;
  int crits = 0, parries = 0, specials = 0, dodges = 0, maxCombo = 0;

  Fight._(this.player, this.enemy, this.opp, this.rng, this.ai, this.winsNeeded,
      this.versus, this.roundLength)
      : roundTime = roundLength;

  /// Бой против ИИ. [startHpFrac] — доля здоровья в начале (арена).
  factory Fight.start(Save s, Opponent o,
      {Random? rng, int winsNeeded = 2, double roundLength = 60, double startHpFrac = 1.0}) {
    final r = rng ?? Random();
    final w = weaponById(s.weapon);
    final a = armorById(s.armor);
    final m = magicById(s.magic);
    final am = amuletById(s.amulet);
    final p = Fighter(200, 1,
        maxHp: s.maxHp,
        speed: 215 * (1 + am.speed),
        dmgMul: s.dmgMul,
        defense: a.defense,
        weapon: w,
        magic: m,
        critBonus: am.crit,
        lifesteal: am.lifesteal,
        rageBonus: am.rage,
        energyRegen: s.energyRegen);
    p.hp = (p.maxHp * startHpFrac).clamp(1.0, p.maxHp);
    final d = s.difficulty;
    final hpK = [0.8, 1.0, 1.3][d];
    final dmgK = [0.75, 1.0, 1.3][d];
    final ew = weapons[o.weapon.clamp(0, weapons.length - 1)];
    final e = Fighter(600, -1,
        maxHp: o.hp * hpK,
        speed: o.speed,
        dmgMul: o.dmg * dmgK / ew.dmg,
        defense: o.boss ? 0.15 : 0.0,
        weapon: ew,
        magic: magics[o.magic.clamp(0, magics.length - 1)],
        critBonus: o.boss ? 0.06 : 0.0);
    return Fight._(p, e, o, r, AI(o, r), winsNeeded, false, roundLength);
  }

  /// Бой вдвоём на одном телефоне: оба бойца с одинаковым снаряжением.
  factory Fight.versus({Random? rng}) {
    Fighter mk(double x, int f) => Fighter(x, f,
        maxHp: 140,
        speed: 220,
        dmgMul: 1.0,
        defense: 0.1,
        weapon: weapons[4],
        magic: magics[1]);
    const o = Opponent('Игрок 2', 1, 140, 10, 220, 0.5, 0.2, 0.3, 0);
    return Fight._(mk(200, 1), mk(600, -1), o, rng ?? Random(), null, 2, true, 60);
  }

  bool get roundActive => phase == Phase.fight;

  void update(double dt, Input pin, [Input? p2]) {
    events.clear();
    _updateVisuals(dt);
    if (hitStop > 0) {
      hitStop -= dt;
      return;
    }
    switch (phase) {
      case Phase.intro:
        _physics(player, dt);
        _physics(enemy, dt);
        phaseT -= dt;
        for (final f in [player, enemy]) {
          f.facing = f.x <= (f == player ? enemy.x : player.x) ? 1 : -1;
        }
        if (phaseT <= 0) phase = Phase.fight;
        return;
      case Phase.fight:
        _fightStep(dt, pin, p2);
        return;
      case Phase.roundEnd:
        final sdt = dt * timeScale;
        phaseT -= dt;
        timeScale = min(1.0, timeScale + dt * 0.4);
        _physics(player, sdt);
        _physics(enemy, sdt);
        if (phaseT <= 0) {
          final matchOver = pWins >= winsNeeded || eWins >= winsNeeded;
          if (matchOver) {
            phase = Phase.matchEnd;
            playerWon = pWins >= winsNeeded;
          } else {
            _nextRound();
          }
        }
        return;
      case Phase.matchEnd:
        _physics(player, dt);
        _physics(enemy, dt);
        return;
    }
  }

  void _updateVisuals(double dt) {
    shake = max(0, shake - dt * 40);
    for (final p in particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy -= p.grav * dt;
      p.life -= dt;
    }
    particles.removeWhere((p) => p.life <= 0);
    for (final f in floaters) {
      f.y += 40 * dt;
      f.life -= dt;
    }
    floaters.removeWhere((f) => f.life <= 0);
  }

  void _nextRound() {
    round++;
    phase = Phase.intro;
    phaseT = 1.5;
    roundTime = roundLength;
    timeScale = 1;
    for (final f in [player, enemy]) {
      final p = identical(f, player);
      f.x = p ? 200 : 600;
      f.facing = p ? 1 : -1;
      f.y = 0;
      f.vx = f.vy = 0;
      f.hp = f.maxHp;
      f.energy = 100;
      f.act = Act.none;
      f.hurtT = f.stunT = f.recoverT = f.invT = 0;
      f.burnT = f.slowT = 0;
      f.blocking = false;
      f.combo = 0;
      f.bufferT = 0;
    }
    projectiles.clear();
  }

  void _fightStep(double dt, Input pin, Input? p2) {
    time(dt);
    final ein = versus ? (p2 ?? Input()) : ai!.think(dt, enemy, player, this);
    _control(player, pin, dt, enemy);
    _control(enemy, ein, dt, player);
    _physics(player, dt);
    _physics(enemy, dt);
    _separate();
    _resolveHits(player, enemy);
    _resolveHits(enemy, player);
    _projectiles(dt);
    for (final f in [player, enemy]) {
      f.energy = min(100, f.energy + f.energyRegen * dt);
      f.rage = min(100, f.rage + 1.2 * dt);
    }
    if (!enemy.alive || !player.alive) {
      _endRound(player.alive);
    } else if (roundTime <= 0) {
      final pf = player.hp / player.maxHp, ef = enemy.hp / enemy.maxHp;
      _endRound(pf >= ef);
    }
  }

  void time(double dt) {
    elapsed += dt;
    roundTime -= dt;
  }

  void _endRound(bool playerWinsRound) {
    roundWinnerIsPlayer = playerWinsRound;
    if (playerWinsRound) {
      pWins++;
    } else {
      eWins++;
    }
    phase = Phase.roundEnd;
    phaseT = 2.2;
    timeScale = 0.3;
    for (final f in [player, enemy]) {
      f.blocking = false;
      f.act = Act.none;
    }
  }

  void _control(Fighter f, Input i, double dt, Fighter foe) {
    f.invT = max(0, f.invT - dt);
    f.dodgeCd = max(0, f.dodgeCd - dt);
    f.chainT = max(0, f.chainT - dt);
    f.slowT = max(0, f.slowT - dt);
    f.bufferT = max(0, f.bufferT - dt);
    if (f.comboT > 0) {
      f.comboT -= dt;
      if (f.comboT <= 0) f.combo = 0;
    }
    if (f.burnT > 0 && f.alive) {
      f.burnT -= dt;
      f.hp = max(0, f.hp - f.burnDps * dt);
      if (rng.nextDouble() < 0.3) _spark(f.x, f.y + 60, 0xFFFF7A1A, 1, 60);
    }
    if (!f.alive) {
      f.blocking = false;
      return;
    }
    if (f.stunT > 0) {
      f.stunT -= dt;
      f.blocking = false;
      return;
    }
    if (f.hurtT > 0) {
      f.hurtT -= dt;
      f.blocking = false;
      if (f.hurtT <= 0) f.recoverT = 0.45;
      return;
    }
    f.recoverT = max(0, f.recoverT - dt);

    if (f.attacking) {
      f.attackT += dt;
      if (i.attack != Act.none) {
        f.buffer = i.attack;
        f.bufferT = 0.28;
      }
      if (f.act == Act.dodge) {
        f.vx = f.dodgeDir * 430 * (1 - f.attackProgress * 0.6);
      } else {
        f.vx *= 0.85;
      }
      if (f.attackT >= f.attackTotal) {
        if (f.act == Act.punch) f.chainT = 0.55;
        f.act = Act.none;
        f.attackT = 0;
      }
      return;
    }

    if (!f.airborne) f.facing = foe.x >= f.x ? 1 : -1;
    var want = i.attack;
    if (want == Act.none && f.bufferT > 0) want = f.buffer;

    if (i.block && !f.airborne && want == Act.none) {
      if (!f.blocking) f.blockT = 0;
      f.blocking = true;
      f.blockT += dt;
      f.vx = 0;
      return;
    }
    f.blocking = false;
    f.blockT = 0;

    if (!f.airborne) {
      f.vx = i.move.clamp(-1.0, 1.0) * f.speed;
      if (i.move != 0) f.walkPhase += dt * 10;
      if (i.jump) {
        f.vy = jumpSpeed;
        events.add(FightEvent(evJump, identical(f, player)));
      }
    }
    if (want != Act.none) _startAttack(f, want, i);
  }

  void _startAttack(Fighter f, Act a, Input i) {
    f.buffer = Act.none;
    f.bufferT = 0;
    final isP = identical(f, player);
    switch (a) {
      case Act.magic:
        if (f.magic.id == 'none' || f.energy < f.magic.cost) return;
        f.energy -= f.magic.cost;
        f.act = Act.magic;
        f.attackTotal = 0.5;
        break;
      case Act.special:
        if (f.rage < 100) return;
        f.rage = 0;
        f.act = Act.special;
        f.attackTotal = 0.9;
        f.invT = 0.9;
        f.vx = 0;
        if (isP) specials++;
        break;
      case Act.dodge:
        if (f.dodgeCd > 0 || f.airborne) return;
        f.act = Act.dodge;
        f.attackTotal = 0.32;
        f.invT = 0.32;
        f.dodgeCd = 0.8;
        f.dodgeDir = i.move != 0 ? i.move.sign : -f.facing.toDouble();
        break;
      case Act.punch:
        f.chain = f.chainT > 0 ? min(f.chain + 1, 2) : 0;
        f.act = a;
        f.attackTotal = f.moveStats(a).total;
        f.vx = f.facing * 70.0;
        break;
      default:
        if (a == Act.none) return;
        if (a != Act.punch) f.chain = 0;
        f.act = a;
        f.attackTotal = f.moveStats(a).total;
        f.vx = f.facing * (a == Act.weapon ? 120.0 : 70.0);
        events.add(FightEvent(evSwing, isP));
    }
    f.attackT = 0;
    f.hitDone = false;
    f.heavyHit = false;
  }

  void _physics(Fighter f, double dt) {
    if (f.airborne || f.vy > 0) {
      f.vy -= gravity * dt;
      f.y += f.vy * dt;
      if (f.y <= 0) {
        f.y = 0;
        f.vy = 0;
      }
    }
    f.x = (f.x + f.vx * dt).clamp(30.0, worldW - 30);
    if (f.hurtT > 0 || !f.alive) f.vx *= 0.9;
  }

  void _separate() {
    if (player.airborne || enemy.airborne) return;
    final dx = enemy.x - player.x;
    if (dx.abs() < 34) {
      final push = (34 - dx.abs()) / 2;
      final s = dx >= 0 ? 1 : -1;
      player.x = (player.x - s * push).clamp(30.0, worldW - 30);
      enemy.x = (enemy.x + s * push).clamp(30.0, worldW - 30);
    }
  }

  void _resolveHits(Fighter a, Fighter d) {
    if (!a.attacking || a.hitDone || !a.alive) return;
    final isP = identical(a, player);
    if (a.act == Act.magic) {
      if (a.attackProgress >= 0.5) {
        a.hitDone = true;
        final m = a.magic;
        for (var k = 0; k < m.count; k++) {
          final spread = m.count == 1 ? 0.0 : (k - (m.count - 1) / 2) * 90.0;
          projectiles.add(Projectile(a.x + 30.0 * a.facing, a.y + 55, m.speed * a.facing, spread,
              m.dmg * a.dmgMul, m.color, isP, m.fx));
        }
        events.add(FightEvent(evMagic, isP));
        _spark(a.x + 30.0 * a.facing, a.y + 55, m.color, 10, 160);
      }
      return;
    }
    if (a.act == Act.dodge || a.act == Act.none) return;
    final st = a.moveStats(a.act);
    if (a.attackProgress < st.at) return;
    a.hitDone = true;
    if (a.act == Act.special) {
      shake = 16;
      events.add(FightEvent(evSpecial, isP));
      _burst(a.x, a.y + 40, 0xFFFFFFFF, 30, 380);
      final dx = (d.x - a.x).abs();
      if (dx <= st.reach && (d.y - a.y).abs() < 130) {
        _damage(a, d, st.dmg * a.dmgMul, unblock: true, heavy: true);
      }
      return;
    }
    final dx = (d.x - a.x) * a.facing;
    if (dx < -10 || dx > st.reach + 18) return;
    if ((d.y - a.y).abs() > 90) return;
    final heavy = a.act == Act.punch && a.chain >= 2 || a.act == Act.kick || (a.act == Act.weapon && a.weapon.dmg >= 30);
    _damage(a, d, st.dmg * a.dmgMul, heavy: heavy);
  }

  /// Нанести урон. Возвращает фактический урон.
  double _damage(Fighter a, Fighter d, double raw,
      {bool unblock = false,
      bool heavy = false,
      bool ranged = false,
      MagicFx fx = MagicFx.none}) {
    if (!d.alive) return 0;
    final aIsP = identical(a, player);
    final dIsP = identical(d, player);
    if (d.invT > 0) {
      if (dIsP) dodges++;
      events.add(FightEvent(evDodge, dIsP));
      floaters.add(Floater(d.x, d.y + 110, 'мимо', 0xFFBBBBBB, false));
      return 0;
    }
    final pierce = fx == MagicFx.pierce;
    final facingAttacker = d.facing == -a.facing || ranged;
    if (d.blocking && facingAttacker && !d.airborne && !unblock) {
      if (d.blockT < 0.18 && !ranged) {
        // парирование: урона нет, атакующий оглушён, ярость растёт
        if (dIsP) parries++;
        a.stunT = 0.7;
        a.act = Act.none;
        a.attackT = 0;
        d.rage = min(100, d.rage + 18);
        events.add(FightEvent(evParry, dIsP));
        floaters.add(Floater(d.x, d.y + 120, 'ПАРИРОВАНИЕ', 0xFF7CE8FF, true));
        _burst(d.x + d.facing * 24.0, d.y + 70, 0xFF7CE8FF, 14, 260);
        hitStop = 0.1;
        shake = 6;
        return 0;
      }
      if (!pierce) {
        final dmg = raw * 0.15 * (1 - d.defense);
        d.hp = max(0, d.hp - dmg);
        d.energy = max(0, d.energy - raw * 0.7);
        if (d.energy <= 0) {
          d.stunT = 0.6;
          d.blocking = false;
          floaters.add(Floater(d.x, d.y + 120, 'БЛОК ПРОБИТ', 0xFFFFA040, true));
        }
        d.vx = a.facing * 70.0;
        if (dIsP) took += dmg;
        events.add(FightEvent(evBlock, dIsP));
        _spark(d.x + d.facing * 24.0, d.y + 65, 0xFFCCCCCC, 6, 160);
        return dmg;
      }
    }
    var dmgRaw = raw;
    final crit = !ranged && !unblock && rng.nextDouble() < 0.06 + a.critBonus;
    if (crit) {
      dmgRaw *= 1.8;
      if (aIsP) crits++;
    }
    final dmg = dmgRaw * (1 - d.defense);
    d.hp = max(0, d.hp - dmg);
    if (aIsP) dealt += dmg;
    if (dIsP) took += dmg;
    if (a.lifesteal > 0) a.hp = min(a.maxHp, a.hp + dmg * a.lifesteal);
    a.rage = min(100, a.rage + dmg * 0.35 * (1 + a.rageBonus));
    d.rage = min(100, d.rage + dmg * 0.2);
    a.combo++;
    a.comboT = 1.6;
    d.combo = 0;
    if (aIsP) maxCombo = max(maxCombo, a.combo);
    // оглушение; во время "восстановления" серию не продолжить
    final knock = heavy ? 260.0 : 170.0;
    if (d.recoverT <= 0 || unblock) {
      d.hurtT = heavy ? 0.4 : 0.26;
      d.act = Act.none;
      d.attackT = 0;
      d.blocking = false;
    }
    d.vx = a.facing * (d.alive ? knock : knock * 1.6);
    if (fx == MagicFx.burn) {
      d.burnT = 3;
      d.burnDps = max(d.burnDps, 3 + raw * 0.1);
    } else if (fx == MagicFx.slow) {
      d.slowT = 3;
    } else if (fx == MagicFx.stun) {
      d.stunT = 0.6;
      d.act = Act.none;
    }
    events.add(FightEvent(crit ? evCrit : evHit, dIsP));
    hitStop = crit ? 0.12 : (heavy ? 0.08 : 0.045);
    shake = max(shake, min(14, 3 + dmg * 0.45));
    floaters.add(Floater(d.x, d.y + 110, dmg.round().toString(),
        crit ? 0xFFFFD84A : 0xFFFFFFFF, crit));
    _burst(d.x, d.y + 62, crit ? 0xFFFFD84A : 0xFFFF5A4A, crit ? 16 : 9, crit ? 320 : 220);
    return dmg;
  }

  void _projectiles(double dt) {
    for (final p in projectiles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
      if (rng.nextDouble() < 0.7) _spark(p.x, p.y, p.color, 1, 50);
      final t = p.fromPlayer ? enemy : player;
      final a = p.fromPlayer ? player : enemy;
      if (t.alive && (p.x - t.x).abs() < 28 && (p.y - (t.y + 55)).abs() < 70) {
        final dealtDmg = _damage(a, t, p.dmg, ranged: true, fx: p.fx);
        if (dealtDmg > 0 || t.invT <= 0) p.life = 0;
        _burst(p.x, p.y, p.color, 12, 240);
      }
      if (p.x < -20 || p.x > worldW + 20 || p.y < -20) p.life = 0;
    }
    projectiles.removeWhere((p) => p.life <= 0);
  }

  void _spark(double x, double y, int color, int n, double speed) {
    for (var k = 0; k < n; k++) {
      final a = rng.nextDouble() * 2 * pi;
      final s = speed * (0.3 + rng.nextDouble() * 0.7);
      particles.add(Particle(x, y, cos(a) * s, sin(a) * s, 0.25 + rng.nextDouble() * 0.2,
          2 + rng.nextDouble() * 2, color, 200));
    }
  }

  void _burst(double x, double y, int color, int n, double speed) {
    for (var k = 0; k < n; k++) {
      final a = rng.nextDouble() * 2 * pi;
      final s = speed * (0.3 + rng.nextDouble() * 0.7);
      particles.add(Particle(x, y, cos(a) * s, sin(a) * s, 0.35 + rng.nextDouble() * 0.35,
          2.5 + rng.nextDouble() * 3, color, 500));
    }
  }

  /// Звёзды за победу: 1 — победа, 2 — без потерянных раундов, 3 — ещё и >50% здоровья.
  int starsEarned() {
    if (playerWon != true) return 0;
    var s = 1;
    if (eWins == 0) {
      s = 2;
      if (player.hp / player.maxHp > 0.5) s = 3;
    }
    return s;
  }
}

/// ИИ противника: 5 стилей поведения, блок, уклонение, магия, супер-удар.
class AI {
  final Opponent o;
  final Random rng;
  double _think = 0, _blockT = 0, _backT = 0;
  Input _cur = Input();
  AI(this.o, this.rng);

  Input think(double dt, Fighter me, Fighter foe, Fight fight) {
    if (!me.alive || !fight.roundActive) return Input();
    _think -= dt;
    _blockT = max(0, _blockT - dt);
    _backT = max(0, _backT - dt);
    final i = Input();
    if (_blockT > 0) {
      i.block = true;
      return i;
    }
    final dist = (foe.x - me.x).abs();
    final toward = (foe.x > me.x ? 1 : -1).toDouble();
    final reach = me.weapon.reach;
    if (_think <= 0) {
      _think = o.reaction * (0.7 + rng.nextDouble() * 0.6);
      _cur = Input();
      final cornered = me.x < 70 || me.x > worldW - 70;
      // супер-удар
      if (me.rage >= 100 && dist < 170) {
        _cur.attack = Act.special;
      }
      // реакция на атаку игрока
      else if (foe.attacking && foe.act != Act.dodge && dist < foe.weapon.reach + 50 &&
          rng.nextDouble() < o.blockChance * 2.0) {
        if (o.style == 4 && me.dodgeCd <= 0 && rng.nextDouble() < 0.6) {
          _cur.attack = Act.dodge;
          _cur.move = -toward;
        } else {
          _blockT = 0.3 + rng.nextDouble() * 0.25;
          _cur.block = true;
          return _cur;
        }
      }
      // маг держит дистанцию и стреляет
      else if (o.style == 3 && !cornered) {
        if (me.magic.id != 'none' && me.energy >= me.magic.cost && dist > 150 &&
            rng.nextDouble() < 0.7) {
          _cur.attack = Act.magic;
        } else if (dist < 220) {
          _cur.move = -toward;
        } else if (dist > 420) {
          _cur.move = toward;
        } else if (dist < reach && rng.nextDouble() < o.aggression) {
          _cur.attack = Act.weapon;
        }
      } else if (dist > reach * 0.85) {
        if (me.magic.id != 'none' && me.energy >= me.magic.cost && dist > 240 &&
            rng.nextDouble() < 0.25) {
          _cur.attack = Act.magic;
        } else if (o.style == 2 && dist < reach * 1.8) {
          // черепаха выжидает у границы досягаемости
          if (rng.nextDouble() < 0.4) _cur.move = toward;
        } else {
          _cur.move = toward;
          if (o.style == 4 && rng.nextDouble() < 0.12) _cur.jump = true;
          if (o.style == 4 && dist < reach * 2.2 && me.dodgeCd <= 0 && rng.nextDouble() < 0.15) {
            _cur.attack = Act.dodge;
            _cur.move = toward;
          }
        }
      } else {
        final aggr = (o.aggression + (o.style == 1 ? 0.2 : 0) - (o.style == 2 ? 0.1 : 0)).clamp(0.0, 0.95);
        if (rng.nextDouble() < aggr) {
          final r = rng.nextDouble();
          _cur.attack = r < 0.45 ? Act.weapon : (r < 0.75 ? Act.punch : Act.kick);
        } else if (rng.nextDouble() < (o.style == 2 ? 0.5 : 0.35)) {
          _backT = 0.3;
        }
      }
    }
    if (_backT > 0) _cur.move = -toward;
    i
      ..move = _cur.move
      ..jump = _cur.jump
      ..block = _cur.block
      ..attack = _cur.attack;
    _cur.attack = Act.none;
    _cur.jump = false;
    return i;
  }
}
