// Yfee Duel — экран боя и сенсорное управление. Разработчик: @yfeeeee
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../game/engine.dart';
import '../game/models.dart';
import '../game/painter.dart';

class FightScreen extends StatefulWidget {
  final Save save;
  final int index; // номер противника
  const FightScreen({super.key, required this.save, required this.index});

  @override
  State<FightScreen> createState() => _FightScreenState();
}

class _FightScreenState extends State<FightScreen> with SingleTickerProviderStateMixin {
  late final Fight fight;
  late final Ticker ticker;
  final input = Input();
  Act queued = Act.none;
  Duration last = Duration.zero;
  bool paused = false;
  bool finished = false;

  Opponent get opp => opponents[widget.index];

  @override
  void initState() {
    super.initState();
    fight = Fight.start(widget.save, opp);
    ticker = createTicker(_tick)..start();
  }

  void _tick(Duration t) {
    final dt = last == Duration.zero ? 0.016 : (t - last).inMicroseconds / 1e6;
    last = t;
    if (paused) return;
    input.attack = queued;
    queued = Act.none;
    fight.update(dt.clamp(0.001, 0.033), input);
    input.jump = false;
    if (fight.playerWon != null && !finished) {
      finished = true;
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() {});
      });
    }
    setState(() {});
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  Widget _hud() {
    Widget bar(Fighter f, String name, Color col, bool right) => Expanded(
          child: Column(
            crossAxisAlignment: right ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (f.hp / f.maxHp).clamp(0.0, 1.0),
                  minHeight: 12,
                  color: col,
                  backgroundColor: Colors.black54,
                ),
              ),
              const SizedBox(height: 2),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (f.energy / 100).clamp(0.0, 1.0),
                  minHeight: 5,
                  color: const Color(0xFF5CC8FF),
                  backgroundColor: Colors.black54,
                ),
              ),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(children: [
        bar(fight.player, 'Ты', const Color(0xFF4AE06A), false),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: IconButton(
            icon: const Icon(Icons.pause_circle, color: Colors.white70),
            onPressed: () => setState(() => paused = true),
          ),
        ),
        bar(fight.enemy, opp.name, const Color(0xFFE04A4A), true),
      ]),
    );
  }

  Widget _btn(String label, {Act? act, VoidCallback? down, VoidCallback? up, double size = 62, Color? color}) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) {
        if (act != null) queued = act;
        down?.call();
      },
      onPointerUp: (_) => up?.call(),
      onPointerCancel: (_) => up?.call(),
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.all(4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: (color ?? Colors.white).withValues(alpha: 0.18),
          border: Border.all(color: (color ?? Colors.white).withValues(alpha: 0.7), width: 2),
        ),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _controls() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _btn('◀', size: 70, down: () => input.move = -1, up: () { if (input.move < 0) input.move = 0; }),
          _btn('▶', size: 70, down: () => input.move = 1, up: () { if (input.move > 0) input.move = 0; }),
          _btn('Прыжок', down: () => input.jump = true),
          const Spacer(),
          _btn('Блок', color: Colors.lightBlueAccent, down: () => input.block = true, up: () => input.block = false),
          _btn('Магия', act: Act.magic, color: Colors.purpleAccent),
          Column(mainAxisSize: MainAxisSize.min, children: [
            _btn('Кулак', act: Act.punch, size: 56),
            _btn('Нога', act: Act.kick, size: 56),
          ]),
          _btn(fight.player.weapon.name, act: Act.weapon, size: 78, color: Colors.redAccent),
        ],
      ),
    );
  }

  Widget _overlay() {
    final won = fight.playerWon;
    if (paused) {
      return _panel('Пауза', [
        FilledButton(onPressed: () => setState(() => paused = false), child: const Text('Продолжить')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => Navigator.pop(context, false), child: const Text('Сдаться')),
      ]);
    }
    if (won == null || !finished) return const SizedBox.shrink();
    return _panel(won ? 'Победа!' : 'Поражение', [
      if (won) Text('+${opp.reward} монет', style: const TextStyle(color: Colors.amber, fontSize: 20)),
      const SizedBox(height: 12),
      FilledButton(
        style: FilledButton.styleFrom(backgroundColor: won ? Colors.green : Colors.red),
        onPressed: () => Navigator.pop(context, won),
        child: Text(won ? 'Дальше' : 'Назад'),
      ),
    ]);
  }

  Widget _panel(String title, List<Widget> children) => Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white24)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...children,
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: FightPainter(fight, opp.color, opp.act))),
          Positioned(top: 0, left: 0, right: 0, child: SafeArea(child: _hud())),
          Positioned(bottom: 0, left: 0, right: 0, child: SafeArea(child: _controls())),
          _overlay(),
        ]),
      ),
    );
  }
}
