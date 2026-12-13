// Yfee Duel — боевое ядро (чистый Dart, без UI). Разработчик: @yfeeeee
import 'dart:math';
import 'models.dart';

enum Act { none, punch, kick, weapon, magic }

const worldW = 800.0;
const gravity = 1700.0;
const jumpSpeed = 600.0;

class Input {
  double move = 0; // -1..1
  bool jump = false, block = false;
  Act attack = Act.none;
}

class Projectile {
  double x, y, vx, life;
  final double dmg;
  final int color;
  final bool fromPlayer;
  Projectile(this.x, this.y, this.vx, this.dmg, this.color, this.fromPlayer)
      : life = 1.8;
}

class Fighter {
  double x, y = 0, vx = 0, vy = 0;
  int facing;
  double hp, maxHp, energy = 100;
  double speed, dmgMul, defense;
  final Weapon weapon;
  final Magic magic;
  Act act = Act.none;
  double attackT = 0, attackTotal = 0, hurtT = 0, stunT = 0;
  bool hitDone = false, blocking = false;
  double walkPhase = 0;

  Fighter(this.x, this.facing,
      {required this.maxHp,
      required this.speed,
      required this.dmgMul,
      required this.defense,
      required this.weapon,
      required this.magic})
      : hp = maxHp;

  bool get alive => hp > 0;
  bool get attacking => act != Act.none;
  bool get airborne => y > 0;
  double get attackProgress => attackTotal <= 0 ? 0 : attackT / attackTotal;

  // Параметры ударов: (урон, дальность, момент попадания 0..1, длительность)
  ({double dmg, double reach, double at, double total}) moveStats(Act a) {
    switch (a) {
      case Act.punch:
        return (dmg: 6, reach: 62, at: 0.35, total: 0.30);
      case Act.kick:
        return (dmg: 10, reach: 80, at: 0.45, total: 0.45);
      case Act.weapon:
        return (dmg: weapon.dmg, reach: weapon.reach, at: 0.45, total: weapon.total);
      default:
        return (dmg: 0, reach: 0, at: 1, total: 0.5);
    }
  }
}

class HitEvent {
  final double x, y;
  final bool blocked, onPlayer;
  HitEvent(this.x, this.y, this.blocked, this.onPlayer);
}

class Fight {
  final Fighter player, enemy;
  final List<Projectile> projectiles = [];
  final List<HitEvent> events = []; // очищается каждый кадр
  double time = 0;
  bool? playerWon; // null — бой идёт
  final Opponent opp;
  final Random rng;
  final AI ai;

  Fight._(this.player, this.enemy, this.opp, this.rng) : ai = AI(opp, rng);

  factory Fight.start(Save s, Opponent o, {Random? rng}) {
    final r = rng ?? Random();
    final w = weaponById(s.weapon);
    final a = armorById(s.armor);
    final m = magicById(s.magic);
    final p = Fighter(200, 1,
        maxHp: s.maxHp, speed: 210, dmgMul: s.dmgMul, defense: a.defense, weapon: w, magic: m);
    // Босс/противник: оружие подбираем по акту, урон задаёт сам противник
    final ew = o.act == 1 ? weapons[1] : (o.act == 2 ? weapons[3] : weapons[5]);
    final e = Fighter(600, -1,
        maxHp: o.hp,
        speed: o.speed,
        dmgMul: o.dmg / ew.dmg,
        defense: o.boss ? 0.15 : 0.0,
        weapon: ew,
        magic: o.usesMagic ? magics[o.act == 3 ? 3 : 1] : magics[0]);
    return Fight._(p, e, o, r);
  }

  void update(double dt, Input pin) {
    if (playerWon != null) {
      // дать упасть и доиграть анимации
      _physics(player, dt);
      _physics(enemy, dt);
      return;
    }
    time += dt;
    events.clear();
    final ein = ai.think(dt, enemy, player, this);
    _control(player, pin, dt, enemy);
    _control(enemy, ein, dt, player);
    _physics(player, dt);
    _physics(enemy, dt);
    _resolveHits(player, enemy);
    _resolveHits(enemy, player);
    _projectiles(dt);
    for (final f in [player, enemy]) {
      f.energy = min(100, f.energy + 9 * dt);
    }
    if (!enemy.alive) playerWon = true;
    if (!player.alive) playerWon = false;
  }

  void _control(Fighter f, Input i, double dt, Fighter foe) {
    if (!f.alive) return;
    f.hurtT = max(0, f.hurtT - dt);
    f.stunT = max(0, f.stunT - dt);
    f.blocking = false;
    if (f.hurtT > 0 || f.stunT > 0) return;
    // развернуться к врагу, когда не бьём
    if (!f.attacking && !f.airborne) f.facing = foe.x >= f.x ? 1 : -1;
    if (f.attacking) {
      f.attackT += dt;
      if (f.attackT >= f.attackTotal) {
        f.act = Act.none;
        f.attackT = 0;
      }
      f.vx *= 0.8;
      return;
    }
    if (i.block && !f.airborne) {
      f.blocking = true;
      f.vx = 0;
      return;
    }
    if (!f.airborne) {
      f.vx = i.move.clamp(-1.0, 1.0) * f.speed;
      if (i.move != 0) f.walkPhase += dt * 10;
      if (i.jump) f.vy = jumpSpeed;
    }
    if (i.attack != Act.none) _startAttack(f, i.attack);
  }

  void _startAttack(Fighter f, Act a) {
    if (a == Act.magic) {
      if (f.magic.id == 'none' || f.energy < f.magic.cost) return;
      f.energy -= f.magic.cost;
      f.act = Act.magic;
      f.attackTotal = 0.5;
      f.attackT = 0;
      f.hitDone = false;
      return;
    }
    final st = f.moveStats(a);
    f.act = a;
    f.attackTotal = st.total;
    f.attackT = 0;
    f.hitDone = false;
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
    if (f.hurtT > 0) f.vx *= 0.9;
    if (!f.alive) f.vx *= 0.9;
  }

  void _resolveHits(Fighter a, Fighter d) {
    if (!a.attacking || a.hitDone || !a.alive) return;
    if (a.act == Act.magic) {
      if (a.attackProgress >= 0.5) {
        a.hitDone = true;
        final isPlayer = identical(a, player);
        final dmg = a.magic.dmg * a.dmgMul;
        projectiles.add(Projectile(a.x + 30.0 * a.facing, a.y + 55, 420.0 * a.facing,
            dmg, a.magic.color, isPlayer));
      }
      return;
    }
    final st = a.moveStats(a.act);
    if (a.attackProgress < st.at) return;
    a.hitDone = true;
    final dx = (d.x - a.x) * a.facing;
    if (dx < -10 || dx > st.reach + 18) return;
    if ((d.y - a.y).abs() > 90) return;
    _damage(a, d, st.dmg * a.dmgMul);
  }

  /// Нанести урон. Возвращает фактический урон.
  double _damage(Fighter a, Fighter d, double raw) {
    if (!d.alive) return 0;
    final isPlayerHit = identical(d, player);
    final facingAttacker = d.facing == -a.facing;
    if (d.blocking && facingAttacker && !d.airborne) {
      final dmg = raw * 0.15 * (1 - d.defense);
      d.hp = max(0, d.hp - dmg);
      d.energy = max(0, d.energy - raw * 0.6);
      if (d.energy <= 0) d.stunT = 0.5; // пробит блок
      d.vx = a.facing * 60.0;
      events.add(HitEvent(d.x, d.y + 60, true, isPlayerHit));
      return dmg;
    }
    final dmg = raw * (1 - d.defense);
    d.hp = max(0, d.hp - dmg);
    d.hurtT = 0.28;
    d.act = Act.none;
    d.attackT = 0;
    d.vx = a.facing * 170.0;
    if (!d.alive) d.vx = a.facing * 260.0;
    events.add(HitEvent(d.x, d.y + 60, false, isPlayerHit));
    return dmg;
  }

  void _projectiles(double dt) {
    for (final p in projectiles) {
      p.x += p.vx * dt;
      p.life -= dt;
      final t = p.fromPlayer ? enemy : player;
      final a = p.fromPlayer ? player : enemy;
      if (t.alive && (p.x - t.x).abs() < 26 && (p.y - (t.y + 55)).abs() < 70) {
        _damage(a, t, p.dmg);
        p.life = 0;
      }
      if (p.x < -20 || p.x > worldW + 20) p.life = 0;
    }
    projectiles.removeWhere((p) => p.life <= 0);
  }
}

/// Простой ИИ противника: дистанция, атаки, блок по реакции.
class AI {
  final Opponent o;
  final Random rng;
  double _think = 0, _blockT = 0, _backT = 0;
  Input _cur = Input();
  AI(this.o, this.rng);

  Input think(double dt, Fighter me, Fighter foe, Fight fight) {
    if (!me.alive) return Input();
    _think -= dt;
    _blockT = max(0, _blockT - dt);
    _backT = max(0, _backT - dt);
    final i = Input();
    if (_blockT > 0) {
      i.block = true;
      return i;
    }
    final dist = (foe.x - me.x).abs();
    final reach = me.weapon.reach;
    if (_think <= 0) {
      _think = o.reaction * (0.7 + rng.nextDouble() * 0.6);
      _cur = Input();
      // реакция на удар игрока
      if (foe.attacking && dist < foe.weapon.reach + 40 && rng.nextDouble() < o.blockChance * 2.2) {
        _blockT = 0.35 + rng.nextDouble() * 0.25;
        _cur.block = true;
        return _cur;
      }
      if (dist > reach * 0.85) {
        if (o.usesMagic && dist > 220 && me.energy >= me.magic.cost && rng.nextDouble() < 0.5) {
          _cur.attack = Act.magic;
        } else {
          _cur.move = (foe.x > me.x ? 1 : -1).toDouble();
          if (rng.nextDouble() < 0.05) _cur.jump = true;
        }
      } else if (rng.nextDouble() < o.aggression) {
        final r = rng.nextDouble();
        _cur.attack = r < 0.45 ? Act.weapon : (r < 0.75 ? Act.punch : Act.kick);
      } else if (rng.nextDouble() < 0.4) {
        _backT = 0.3;
      }
    }
    if (_backT > 0) _cur.move = (foe.x > me.x ? -1 : 1).toDouble();
    i
      ..move = _cur.move
      ..jump = _cur.jump
      ..block = _cur.block
      ..attack = _cur.attack;
    // одноразовые действия сбрасываем
    _cur.attack = Act.none;
    _cur.jump = false;
    return i;
  }
}
