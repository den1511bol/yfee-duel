// Yfee Duel — отрисовка боя: фоны актов, силуэты бойцов, эффекты.
// Разработчик: @yfeeeee
import 'dart:math';
import 'package:flutter/material.dart';
import 'engine.dart';
import 'models.dart';

double _lerp(double a, double b, double t) => a + (b - a) * t;
double _ease(double t) => 1 - (1 - t) * (1 - t);

class FightPainter extends CustomPainter {
  final Fight fight;
  final int act;
  final double t; // время для анимаций
  final int playerArmor, enemyBody;
  final bool bossEnemy;
  FightPainter(this.fight, this.act, this.t, this.playerArmor, this.enemyBody, this.bossEnemy);

  static const _skies = [
    [Color(0xFF1B1030), Color(0xFFE0703A)],
    [Color(0xFF2A0C0C), Color(0xFFD0401E)],
    [Color(0xFF0B0B22), Color(0xFF6A2FA0)],
    [Color(0xFF020208), Color(0xFF301060)],
  ];

  @override
  void paint(Canvas c, Size size) {
    if (size.width < 10 || size.height < 10) return;
    final s = size.width / worldW;
    final gy = size.height * 0.80;
    final k = s * 1.6; // масштаб бойцов и высоты
    c.save();
    if (fight.shake > 0) {
      c.translate(sin(t * 90) * fight.shake * 0.5, cos(t * 77) * fight.shake * 0.5);
    }
    _background(c, size, gy, s);

    // тени
    for (final f in [fight.player, fight.enemy]) {
      final sh = (1 - (f.y / 220)).clamp(0.3, 1.0);
      c.drawOval(
          Rect.fromCenter(center: Offset(f.x * s, gy + 4), width: 70 * s * sh, height: 12 * s),
          Paint()..color = Colors.black.withValues(alpha: 0.5));
    }

    final pColor = const Color(0xFF0A0A0A);
    _fighter(c, fight.player, s, k, gy, pColor, const Color(0xFF4AA3FF), Color(playerArmor), 1.0);
    _fighter(c, fight.enemy, s, k, gy, Color(enemyBody),
        bossEnemy ? const Color(0xFFFFB040) : const Color(0xFFFF4A4A), const Color(0x00000000), 1.0);

    // ударная волна супер-удара
    for (final f in [fight.player, fight.enemy]) {
      if (f.act == Act.special) {
        final p = f.attackProgress;
        final r = (p < 0.5 ? p * 0.6 : 0.3 + (p - 0.5) * 2.4) * 190 * s;
        c.drawCircle(
            Offset(f.x * s, gy - 40 * k),
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6 * s + 6 * (1 - p)
              ..color = Colors.white.withValues(alpha: (1 - p).clamp(0.0, 1.0) * 0.8));
      }
    }

    for (final p in fight.projectiles) {
      final o = Offset(p.x * s, gy - p.y * k);
      c.drawCircle(o, 20 * s, Paint()..color = Color(p.color).withValues(alpha: 0.3));
      c.drawCircle(o, 11 * s, Paint()..color = Color(p.color));
      c.drawCircle(o, 5 * s, Paint()..color = Colors.white.withValues(alpha: 0.9));
      c.drawLine(
          o,
          o - Offset(p.vx.sign * 38 * s, 0),
          Paint()
            ..color = Color(p.color).withValues(alpha: 0.5)
            ..strokeWidth = 8 * s
            ..strokeCap = StrokeCap.round);
    }

    for (final p in fight.particles) {
      final a = (p.life / p.maxLife).clamp(0.0, 1.0);
      c.drawCircle(Offset(p.x * s, gy - p.y * k), p.size * s * (0.4 + a * 0.6),
          Paint()..color = Color(p.color).withValues(alpha: a));
    }

    for (final fl in fight.floaters) {
      final a = (fl.life / 0.9).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
            text: fl.text,
            style: TextStyle(
                color: Color(fl.color).withValues(alpha: a),
                fontSize: (fl.big ? 24 : 17) * s.clamp(0.8, 1.6),
                fontWeight: FontWeight.w900,
                shadows: [Shadow(color: Colors.black.withValues(alpha: a), blurRadius: 4, offset: const Offset(1, 1))])),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(fl.x * s - tp.width / 2, gy - fl.y * k - tp.height / 2));
    }
    c.restore();
  }

  // ───────────── Фон ─────────────
  void _background(Canvas c, Size size, double gy, double s) {
    final i = (act - 1).clamp(0, 3);
    final rect = Offset.zero & size;
    c.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _skies[i])
              .createShader(rect));
    final px = (fight.player.x + fight.enemy.x - worldW) / 2 * 0.03 * s; // параллакс
    // звёзды
    if (i >= 2) {
      final sp = Paint()..color = Colors.white;
      for (var n = 0; n < 60; n++) {
        final x = ((n * 997) % 1000) / 1000 * size.width;
        final y = ((n * 389) % 1000) / 1000 * gy * 0.7;
        final tw = 0.3 + 0.7 * ((sin(t * 2 + n) + 1) / 2);
        sp.color = Colors.white.withValues(alpha: tw * 0.8);
        c.drawCircle(Offset(x - px * 0.3, y), (n % 3 == 0 ? 1.6 : 1.0) * s.clamp(0.8, 2.0), sp);
      }
    }
    // светило
    final sun = Offset(size.width * 0.75 - px, size.height * 0.26);
    final sunR = size.height * (i == 1 ? 0.16 : 0.11);
    final sunCol = [const Color(0xFFFFD9A0), const Color(0xFFFF6A30), const Color(0xFFE0D0FF), const Color(0xFF9040FF)][i];
    c.drawCircle(sun, sunR * 1.8, Paint()..color = sunCol.withValues(alpha: 0.14));
    c.drawCircle(sun, sunR, Paint()..color = sunCol.withValues(alpha: 0.75));

    final dark = Paint()..color = const Color(0xFF05050A);
    final mid = Paint()..color = const Color(0xFF0B0A12);
    // дальний план
    final far = Path()..moveTo(0, gy);
    for (var n = 0; n <= 10; n++) {
      final h = 0.10 + 0.13 * ((n * 53 + i * 17) % 7) / 6;
      far.lineTo(size.width * n / 10 - px * 0.6, gy - size.height * h);
    }
    far
      ..lineTo(size.width, gy)
      ..close();
    c.drawPath(far, mid);

    switch (i) {
      case 0: // врата-пагода
        final gx = size.width * 0.5 - px * 1.2, base = gy;
        final w = size.width * 0.22;
        c.drawRect(Rect.fromLTWH(gx - w / 2, base - size.height * 0.30, w * 0.08, size.height * 0.30), dark);
        c.drawRect(Rect.fromLTWH(gx + w / 2 - w * 0.08, base - size.height * 0.30, w * 0.08, size.height * 0.30), dark);
        c.drawRect(Rect.fromLTWH(gx - w * 0.6, base - size.height * 0.33, w * 1.2, size.height * 0.035), dark);
        c.drawRect(Rect.fromLTWH(gx - w * 0.45, base - size.height * 0.28, w * 0.9, size.height * 0.02), dark);
        break;
      case 1: // вулкан, пепел
        final v = Path()
          ..moveTo(size.width * 0.15 - px, gy)
          ..lineTo(size.width * 0.35 - px, gy - size.height * 0.40)
          ..lineTo(size.width * 0.45 - px, gy - size.height * 0.40)
          ..lineTo(size.width * 0.65 - px, gy)
          ..close();
        c.drawPath(v, dark);
        c.drawOval(
            Rect.fromCenter(center: Offset(size.width * 0.40 - px, gy - size.height * 0.40), width: size.width * 0.10, height: size.height * 0.03),
            Paint()..color = const Color(0xFFFF6A20));
        break;
      case 2: // колонны зала
        for (var n = 0; n < 5; n++) {
          final x = size.width * (0.1 + n * 0.2) - px * 1.4;
          c.drawRect(Rect.fromLTWH(x, gy - size.height * 0.55, size.width * 0.04, size.height * 0.55), dark);
          c.drawRect(Rect.fromLTWH(x - size.width * 0.01, gy - size.height * 0.57, size.width * 0.06, size.height * 0.03), dark);
        }
        break;
      default: // парящие скалы и разлом
        for (var n = 0; n < 4; n++) {
          final x = size.width * (0.12 + n * 0.25) - px;
          final y = size.height * (0.25 + 0.1 * ((n * 3) % 4)) + sin(t + n) * 6;
          c.drawOval(Rect.fromCenter(center: Offset(x, y), width: size.width * 0.12, height: size.height * 0.05), dark);
        }
        c.drawLine(
            Offset(size.width * 0.55 - px, 0),
            Offset(size.width * 0.5 - px, gy * 0.6),
            Paint()
              ..color = const Color(0x889040FF)
              ..strokeWidth = 3 * s);
    }
    // пепел / искры / пыль
    final dp = Paint();
    for (var n = 0; n < 24; n++) {
      final sp = 12 + (n % 5) * 6;
      final x = ((n * 211 + t * sp * (i == 1 ? 0.6 : 0.2)) % 1000) / 1000 * size.width;
      final yy = (((n * 331) % 1000) / 1000 * gy - t * sp * (i == 1 ? -1 : 1) * 0.4);
      final y = ((yy % gy) + gy) % gy;
      dp.color = (i == 1 ? const Color(0xFFFF9050) : Colors.white).withValues(alpha: 0.25);
      c.drawCircle(Offset(x, y), (n % 3 + 1) * s.clamp(0.8, 1.8) * 0.8, dp);
    }
    // земля
    final gr = Rect.fromLTWH(0, gy, size.width, size.height - gy);
    c.drawRect(
        gr,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF14121A), Color(0xFF020205)])
              .createShader(gr));
    c.drawLine(Offset(0, gy), Offset(size.width, gy),
        Paint()
          ..color = sunCol.withValues(alpha: 0.35)
          ..strokeWidth = 2);
  }

  // ───────────── Боец ─────────────
  Offset _v(double ang, double len, double dir) => Offset(sin(ang) * len * dir, cos(ang) * len);

  void _fighter(Canvas c, Fighter f, double s, double k, double gy, Color body, Color rim,
      Color armor, double alpha) {
    final dir = f.facing.toDouble();
    final ko = !f.alive;
    final pr = f.attackProgress;
    final breathe = sin(t * 3 + f.x) * 1.2;

    // послеобразы при перекате
    if (f.act == Act.dodge && alpha >= 1.0) {
      for (var g = 1; g <= 3; g++) {
        c.save();
        c.translate(-f.dodgeDir * g * 16 * s, 0);
        _fighter(c, f, s, k, gy, body, rim, armor, 0.18 / g);
        c.restore();
      }
    }

    c.save();
    c.translate(f.x * s, gy - f.y * k);
    c.scale(k, k);
    if (ko) {
      c.rotate(-dir * pi / 2);
      c.translate(0, -8);
    }

    // углы (абсолютные, 0 — вниз, + вперёд)
    var thighF = 0.15, shinF = 0.05, thighB = -0.25, shinB = -0.05;
    var upF = 0.8, loF = 1.7, upB = 0.45, loB = 1.55;
    var lean = 0.0, bob = breathe, headTilt = 0.0;
    Offset? weaponTip;
    Offset? weaponHand;

    final moving = f.vx.abs() > 20 && !f.airborne && !f.attacking;
    if (moving) {
      final ph = f.walkPhase;
      thighF = 0.7 * sin(ph);
      shinF = thighF - 0.5 * max(0, sin(ph + 1.0)) - 0.1;
      thighB = -0.7 * sin(ph);
      shinB = thighB - 0.5 * max(0, -sin(ph + 1.0)) - 0.1;
      upF = 0.6 - 0.3 * sin(ph);
      upB = 0.4 + 0.3 * sin(ph);
      bob = -2 * sin(ph * 2).abs();
    }
    if (f.airborne) {
      thighF = 1.0;
      shinF = -0.3;
      thighB = 0.2;
      shinB = -0.8;
      upF = 1.2;
      loF = 2.0;
      upB = 0.0;
      loB = 0.8;
    }
    switch (f.act) {
      case Act.punch:
        final left = f.chain == 1;
        final e = _ease(pr < 0.5 ? pr * 2 : (1 - pr) * 2);
        final u = _lerp(0.6, 1.57, e), l = _lerp(2.3, 1.57, e);
        if (left) {
          upB = u;
          loB = l;
        } else {
          upF = u;
          loF = l;
        }
        lean = 0.18 * e + (f.chain >= 2 ? 0.1 : 0);
        thighF = 0.5 * e;
        thighB = -0.4;
        if (f.chain >= 2) {
          upB = _lerp(0.6, 1.57, e);
          loB = _lerp(2.3, 1.57, e);
        }
        break;
      case Act.kick:
        final e = _ease(pr < 0.5 ? pr * 2 : (1 - pr) * 2);
        thighF = _lerp(0.2, 1.45, e);
        shinF = _lerp(0.1, 1.55, e);
        lean = -0.22 * e;
        upF = 0.4;
        loF = 1.4;
        upB = -0.5;
        loB = 0.2;
        break;
      case Act.weapon:
        final kind = f.weapon.kind;
        if (kind == 'fist') {
          final e = _ease(pr < 0.5 ? pr * 2 : (1 - pr) * 2);
          upF = _lerp(0.6, 1.57, e);
          loF = _lerp(2.3, 1.57, e);
          lean = 0.2 * e;
        } else if (kind == 'spear' || kind == 'dagger') {
          final e = _ease(pr < 0.45 ? pr / 0.45 : (1 - pr) / 0.55);
          upF = _lerp(0.5, 1.5, e);
          loF = _lerp(1.9, 1.57, e);
          upB = _lerp(0.4, 1.4, e);
          loB = _lerp(1.8, 1.55, e);
          lean = 0.2 * e;
          thighF = 0.45 * e;
          weaponHand = Offset(0, -86 + bob) + _v(upF, 20, dir) + _v(loF, 20, dir);
          weaponTip = weaponHand + _v(1.57, f.weapon.reach * 0.55 + 18 * e, dir);
        } else {
          final a = _lerp(-2.6, 1.55, _ease(pr));
          upF = a;
          loF = a + 0.15;
          upB = a - 0.3;
          loB = a - 0.1;
          lean = _lerp(-0.2, 0.3, pr);
          weaponHand = Offset(0, -86 + bob) + _v(upF, 20, dir) + _v(loF, 20, dir);
          weaponTip = weaponHand + _v(a + 0.1, f.weapon.reach * 0.55, dir);
          // след клинка
          if (pr > 0.15) {
            final trail = Path();
            var first = true;
            for (var q = max(0.0, pr - 0.3); q <= pr; q += 0.03) {
              final aq = _lerp(-2.6, 1.55, _ease(q));
              final h = Offset(0, -86 + bob) + _v(aq, 20, dir) + _v(aq + 0.15, 20, dir);
              final tp = h + _v(aq + 0.1, f.weapon.reach * 0.55, dir);
              if (first) {
                trail.moveTo(tp.dx, tp.dy);
                first = false;
              } else {
                trail.lineTo(tp.dx, tp.dy);
              }
            }
            c.drawPath(
                trail,
                Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 5
                  ..strokeCap = StrokeCap.round
                  ..color = Colors.white.withValues(alpha: 0.55 * (1 - pr * 0.5)));
          }
        }
        break;
      case Act.magic:
        upF = 1.5;
        loF = 1.55;
        upB = 1.3;
        loB = 1.5;
        lean = -0.1;
        break;
      case Act.special:
        final e = _ease(min(1.0, pr * 2));
        upF = _lerp(0.8, 3.0, e);
        loF = _lerp(1.7, 3.1, e);
        upB = _lerp(0.4, 2.8, e);
        loB = _lerp(1.5, 3.0, e);
        thighF = 0.5;
        thighB = -0.5;
        lean = -0.1;
        break;
      case Act.dodge:
        lean = 0.7 * dir.sign * (f.dodgeDir == 0 ? 1 : f.dodgeDir.sign * dir);
        thighF = 1.1;
        shinF = -0.2;
        thighB = 0.6;
        shinB = -0.4;
        upF = 0.9;
        loF = 1.4;
        bob = 22;
        break;
      case Act.none:
        break;
    }
    if (f.blocking) {
      upF = 0.5;
      loF = 2.9;
      upB = 0.3;
      loB = 2.6;
      lean = 0.05;
      thighF = 0.3;
      thighB = -0.3;
    }
    if (f.hurtT > 0) {
      lean = -0.35;
      upF = -0.3;
      loF = 0.2;
      upB = -0.6;
      loB = -0.2;
      headTilt = -0.3;
    }
    if (f.stunT > 0 && f.hurtT <= 0) {
      lean = -0.15;
      headTilt = sin(t * 18) * 0.25;
    }
    if (ko) {
      thighF = 0.3;
      shinF = 0.2;
      thighB = -0.3;
      shinB = -0.2;
      upF = 0.4;
      loF = 0.6;
      upB = -0.3;
      loB = -0.1;
    }

    final hip = Offset(0, -48 + bob);
    final neck = hip + Offset(sin(lean) * 38 * dir, -cos(lean) * 38);
    final head = neck + Offset(sin(lean + headTilt) * 14 * dir, -cos(lean + headTilt) * 14);

    // цвета
    var rimC = rim;
    if (f.burnT > 0) rimC = Color.lerp(rim, const Color(0xFFFF7A1A), 0.7 + 0.3 * sin(t * 20))!;
    if (f.slowT > 0) rimC = Color.lerp(rim, const Color(0xFF5CC8FF), 0.8)!;
    final glow = Paint()
      ..color = rimC.withValues(alpha: 0.5 * alpha)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final solid = Paint()
      ..color = body.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    void seg(Offset a, Offset b, double w) {
      c.drawLine(a, b, glow..strokeWidth = w + 4);
      c.drawLine(a, b, solid..strokeWidth = w);
    }

    void limb(Offset o, double a1, double a2, double w, {bool arm = false}) {
      final l1 = arm ? 20.0 : 24.0, l2 = arm ? 20.0 : 24.0;
      final m = o + _v(a1, l1, dir);
      final e = m + _v(a2, l2, dir);
      seg(o, m, w);
      seg(m, e, w * 0.85);
    }

    // шарф сзади
    final scarf = Path()..moveTo(neck.dx, neck.dy + 2);
    for (var q = 1; q <= 4; q++) {
      final wob = sin(t * 8 + q) * (3 + (f.vx.abs() / 60));
      scarf.lineTo(neck.dx - dir * q * 8 - dir * f.vx.abs() * 0.03 * q, neck.dy + 2 + q * 1.5 + wob);
    }
    c.drawPath(
        scarf,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = rimC.withValues(alpha: 0.85 * alpha));

    // задние конечности
    limb(hip, thighB, shinB, 9);
    final shB = neck + const Offset(0, 4);
    limb(shB, upB, loB, 7, arm: true);
    // торс
    seg(hip, neck, 12);
    // доспех: наплечник и нагрудник
    if (armor.a > 0) {
      c.drawLine(hip + (neck - hip) * 0.35, hip + (neck - hip) * 0.85,
          Paint()
            ..color = armor.withValues(alpha: 0.75 * alpha)
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.round);
      c.drawCircle(neck + const Offset(0, 4), 6, Paint()..color = armor.withValues(alpha: 0.9 * alpha));
    }
    // передние конечности
    limb(hip, thighF, shinF, 9);
    final shF = neck + const Offset(0, 4);
    limb(shF, upF, loF, 7, arm: true);

    // оружие в руке
    final kind = f.weapon.kind;
    Offset hand = shF + _v(upF, 20, dir) + _v(loF, 20, dir);
    double wAng = (f.act == Act.weapon && weaponTip != null && weaponHand != null)
        ? atan2(weaponTip.dx - weaponHand.dx, weaponTip.dy - weaponHand.dy) * dir
        : (f.act == Act.weapon ? 1.0 : 0.9);
    if (f.act != Act.weapon) {
      // оружие в покое — стойка: клинок вверх-вперёд; в других действиях вдоль предплечья
      wAng = (f.act == Act.none && !f.blocking && f.hurtT <= 0) ? 2.4 : loF - 0.2;
    }
    if (!ko && f.act != Act.punch && f.act != Act.kick && kind != 'fist') {
      _weapon(c, f.weapon, hand, wAng, dir, alpha, f.act == Act.weapon ? pr : -1);
    }

    // голова
    c.drawCircle(head, 12.5, Paint()..color = rimC.withValues(alpha: 0.5 * alpha));
    c.drawCircle(head, 10.5, Paint()..color = body.withValues(alpha: alpha));
    // глаза
    final eye = head + Offset(5 * dir, -1);
    c.drawLine(eye, eye + Offset(4 * dir, -1.5),
        Paint()
          ..color = rimC.withValues(alpha: alpha)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);

    // эффекты
    if (f.act == Act.magic) {
      final m = f.magic;
      final r = 6 + 14 * pr;
      final o = hand + Offset(8 * dir, 0);
      c.drawCircle(o, r * 1.8, Paint()..color = Color(m.color).withValues(alpha: 0.25));
      c.drawCircle(o, r, Paint()..color = Color(m.color).withValues(alpha: 0.9));
    }
    if (f.act == Act.special) {
      c.drawCircle(Offset(0, -60), 60 * (0.4 + pr), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.white.withValues(alpha: 0.6 * (1 - pr)));
    }
    if (f.stunT > 0 && f.alive) {
      for (var q = 0; q < 3; q++) {
        final a = t * 8 + q * 2.1;
        c.drawCircle(head + Offset(cos(a) * 14, -16 + sin(a) * 4), 2.6,
            Paint()..color = const Color(0xFFFFE23A));
      }
    }
    if (f.blocking) {
      c.drawArc(
          Rect.fromCenter(center: Offset(26 * dir, -78), width: 44, height: 70),
          dir > 0 ? -1.1 : pi - 1.1 + 0.0,
          2.2,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFF7CE8FF).withValues(alpha: 0.5));
    }
    c.restore();
  }

  void _weapon(Canvas c, Weapon w, Offset hand, double ang, double dir, double alpha, double pr) {
    final len = w.reach * 0.55;
    Offset end(double l) => hand + _v(ang, l, dir);
    final steel = Paint()
      ..color = const Color(0xFFDDE6EE).withValues(alpha: alpha)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final wood = Paint()
      ..color = const Color(0xFF6A4A2A).withValues(alpha: alpha)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    Color? aura;
    if (w.id == 'dragon') aura = const Color(0xFFFFB040);
    if (w.id == 'shadowblade') aura = const Color(0xFFB45CFF);
    switch (w.kind) {
      case 'blade':
        if (aura != null) {
          c.drawLine(hand, end(len), Paint()
            ..color = aura.withValues(alpha: 0.5 * alpha)
            ..strokeWidth = 9
            ..strokeCap = StrokeCap.round);
        }
        c.drawLine(hand, end(len), steel);
        final g = hand + _v(ang + 1.57, 5, dir);
        final g2 = hand + _v(ang - 1.57, 5, dir);
        c.drawLine(g, g2, wood..strokeWidth = 3);
        break;
      case 'axe':
        c.drawLine(hand, end(len), wood);
        final tip = end(len);
        final p = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(tip.dx + _v(ang + 1.0, 16, dir).dx, tip.dy + _v(ang + 1.0, 16, dir).dy)
          ..lineTo(end(len * 0.72).dx, end(len * 0.72).dy)
          ..close();
        c.drawPath(p, Paint()..color = const Color(0xFFB8C2CC).withValues(alpha: alpha));
        break;
      case 'spear':
        c.drawLine(hand - _v(ang, 14, dir), end(len), wood);
        final tip = end(len + 14);
        c.drawLine(end(len), tip, steel..strokeWidth = 5);
        break;
      case 'staff':
        c.drawLine(hand - _v(ang, len * 0.4, dir), end(len * 0.6), wood..strokeWidth = 4);
        c.drawCircle(end(len * 0.6), 3.5, Paint()..color = const Color(0xFFC0A060).withValues(alpha: alpha));
        break;
      case 'dagger':
        c.drawLine(hand, end(18), steel);
        break;
      case 'nunchaku':
        final a2 = ang + (pr >= 0 ? sin(pr * pi * 3) * 1.2 : 0.8);
        final mid = end(16);
        c.drawLine(hand, mid, wood);
        final tip = mid + _v(a2, 18, dir);
        c.drawLine(mid, tip, wood);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant FightPainter old) => true;
}
