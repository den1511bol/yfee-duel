// Yfee Duel — отрисовка силуэтов. Разработчик: @yfeeeee
import 'dart:math';
import 'package:flutter/material.dart';
import 'engine.dart';

class FightPainter extends CustomPainter {
  final Fight fight;
  final int enemyColor;
  final int act;
  FightPainter(this.fight, this.enemyColor, this.act);

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / worldW;
    final gy = size.height * 0.80;
    // небо и луна
    final sky = [
      [const Color(0xFF1B1030), const Color(0xFFE0703A)],
      [const Color(0xFF2A0F0F), const Color(0xFFB8321E)],
      [const Color(0xFF0B0B1F), const Color(0xFF5B2A86)],
    ][(act - 1).clamp(0, 2)];
    c.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: sky)
              .createShader(Offset.zero & size));
    c.drawCircle(Offset(size.width * 0.78, size.height * 0.25), size.height * 0.11,
        Paint()..color = const Color(0x66FFFFFF));
    // силуэт гор
    final mt = Path()..moveTo(0, gy);
    for (var i = 0; i <= 8; i++) {
      mt.lineTo(size.width * i / 8, gy - size.height * (0.12 + 0.10 * ((i * 37) % 5) / 4));
    }
    mt
      ..lineTo(size.width, gy)
      ..close();
    c.drawPath(mt, Paint()..color = const Color(0xAA000000));
    c.drawRect(Rect.fromLTWH(0, gy, size.width, size.height - gy),
        Paint()..color = const Color(0xFF050505));

    _fighter(c, fight.player, s, gy, const Color(0xFF000000), const Color(0xFF4AA3FF));
    _fighter(c, fight.enemy, s, gy, Color(enemyColor == 0 ? 0xFF000000 : enemyColor),
        const Color(0xFFFF4A4A));

    for (final p in fight.projectiles) {
      final o = Offset(p.x * s, gy - p.y * s);
      c.drawCircle(o, 16 * s, Paint()..color = Color(p.color).withValues(alpha: 0.35));
      c.drawCircle(o, 9 * s, Paint()..color = Color(p.color));
    }
    for (final e in fight.events) {
      final o = Offset(e.x * s, gy - e.y * s);
      final col = e.blocked ? const Color(0xFFAAAAAA) : const Color(0xFFFFD84A);
      for (var i = 0; i < 6; i++) {
        final a = i * pi / 3;
        c.drawLine(o + Offset(cos(a), sin(a)) * 8 * s, o + Offset(cos(a), sin(a)) * 24 * s,
            Paint()
              ..color = col
              ..strokeWidth = 3 * s
              ..strokeCap = StrokeCap.round);
      }
    }
  }

  void _fighter(Canvas c, Fighter f, double s, double gy, Color body, Color rim) {
    final fx = f.x * s;
    final fy = gy - f.y * s;
    final dir = f.facing.toDouble();
    c.save();
    c.translate(fx, fy);
    c.scale(s * 1.25, s * 1.25);
    if (!f.alive) {
      c.rotate(-dir * pi / 2);
      c.translate(0, -8);
    }
    final glow = Paint()
      ..color = rim.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    final p = Paint()
      ..color = body == Colors.black ? const Color(0xFF0A0A0A) : body
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    Offset leg(Offset hip, double a, [double l = 45]) =>
        hip + Offset(sin(a) * l * dir, cos(a) * l);
    const hip = Offset(0, -45);
    const sh = Offset(0, -85);
    final pr = f.attackProgress;
    final ext = sin(pr.clamp(0.0, 1.0) * pi);
    final walk = sin(f.walkPhase) * 0.5;

    Offset footA, footB, handA, handB;
    Offset? tip;
    footA = leg(hip, 0.2 + walk + (f.airborne ? 0.6 : 0));
    footB = leg(hip, -0.2 - walk - (f.airborne ? 0.3 : 0));
    handA = sh + Offset(sin(0.5 - walk * 0.4) * 32 * dir, cos(0.5) * 32);
    handB = sh + Offset(sin(-0.3 + walk * 0.4) * 32 * dir, cos(0.3) * 32);

    if (f.blocking) {
      handA = sh + Offset(20 * dir, -22);
      handB = sh + Offset(26 * dir, -8);
    }
    switch (f.act) {
      case Act.punch:
        handA = sh + Offset((20 + 38 * ext) * dir, 4);
        break;
      case Act.kick:
        footA = hip + Offset((22 + 40 * ext) * dir, -6 * ext);
        break;
      case Act.weapon:
        final a = -2.2 + 3.4 * pr.clamp(0.0, 1.0); // замах сверху вниз
        handA = sh + Offset(sin(a + 1.2) * 28 * dir, -cos(a + 1.2) * 14 + 6);
        final len = f.weapon.reach * 0.62;
        tip = handA + Offset(cos(a - 0.6) * len * dir, sin(a - 0.6) * len);
        break;
      case Act.magic:
        handA = sh + Offset((24 + 14 * ext) * dir, -4);
        handB = sh + Offset((18 + 10 * ext) * dir, 2);
        break;
      case Act.none:
        break;
    }
    if (f.hurtT > 0) {
      handA = sh + Offset(-18 * dir, 10);
      handB = sh + Offset(-10 * dir, 16);
    }

    void line(Offset a, Offset b) {
      c.drawLine(a, b, glow);
      c.drawLine(a, b, p);
    }

    line(hip, footB);
    line(hip, footA);
    line(hip, sh + const Offset(0, 6));
    line(sh, handB);
    line(sh, handA);
    c.drawCircle(sh + const Offset(0, -16), 14, Paint()..color = rim.withValues(alpha: 0.5));
    c.drawCircle(sh + const Offset(0, -16), 11, Paint()..color = p.color);
    if (tip != null) {
      c.drawLine(handA, tip,
          Paint()
            ..color = const Color(0xFFCFD8DC)
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant FightPainter old) => true;
}
