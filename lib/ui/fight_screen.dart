// Yfee Duel — экран боя: кампания, арена, дуэль вдвоём. Разработчик: @yfeeeee
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../audio.dart';
import '../game/engine.dart';
import '../game/models.dart';
import '../game/painter.dart';
import 'common.dart';

enum Mode { campaign, arena, versus }

class Pad {
  final Input input = Input();
  Act queued = Act.none;
  void take() {
    input.attack = queued;
    queued = Act.none;
  }

  void clear() {
    input.move = 0;
    input.block = false;
    input.jump = false;
    queued = Act.none;
  }
}

class _Result {
  bool won = false;
  int stars = 0, coins = 0;
  String title = '', note = '';
  List<Achievement> ach = [];
}

class FightScreen extends StatefulWidget {
  final Game game;
  final Mode mode;
  final int index;
  const FightScreen({super.key, required this.game, required this.mode, this.index = 0});

  @override
  State<FightScreen> createState() => _FightScreenState();
}

class _FightScreenState extends State<FightScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late Fight fight;
  late Opponent opp;
  late final Ticker ticker;
  final pad1 = Pad(), pad2 = Pad();
  Duration last = Duration.zero;
  double clock = 0;
  bool paused = false, done = false;
  _Result? result;
  int idx = 0, wave = 1;
  int _lastRound = 0;
  Phase _lastPhase = Phase.intro;
  double arenaHp = 1.0;
  Game get g => widget.game;
  Save get s => g.save;
  Mode get mode => widget.mode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    idx = widget.index;
    _setup();
    ticker = createTicker(_tick)..start();
  }

  void _setup() {
    done = false;
    result = null;
    paused = false;
    pad1.clear();
    pad2.clear();
    switch (mode) {
      case Mode.campaign:
        opp = opponents[idx];
        fight = Fight.start(s, opp);
        break;
      case Mode.arena:
        opp = arenaOpponent(wave);
        fight = Fight.start(s, opp,
            winsNeeded: 1, roundLength: 75, startHpFrac: arenaHp);
        break;
      case Mode.versus:
        fight = Fight.versus();
        opp = const Opponent('Игрок 2', 1, 140, 10, 220, 0.5, 0.2, 0.3, 0);
        break;
    }
    _lastRound = 0;
    _lastPhase = Phase.matchEnd;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st != AppLifecycleState.resumed && !done) setState(() => paused = true);
  }

  void _tick(Duration t) {
    final dt = last == Duration.zero ? 0.016 : (t - last).inMicroseconds / 1e6;
    last = t;
    clock += min(dt, 0.05);
    if (paused) return;
    pad1.take();
    pad2.take();
    fight.update(min(dt, 0.033), pad1.input, mode == Mode.versus ? pad2.input : null);
    pad1.input.jump = false;
    pad2.input.jump = false;
    for (final e in fight.events) {
      Sfx.fightEvent(e);
    }
    if (fight.round != _lastRound) {
      _lastRound = fight.round;
      Sfx.play('gong');
    }
    if (fight.phase != _lastPhase) {
      if (fight.phase == Phase.roundEnd) Sfx.play('ko');
      _lastPhase = fight.phase;
    }
    if (fight.phase == Phase.matchEnd && !done) _finish();
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    super.dispose();
  }

  // ───────── Итоги боя ─────────
  void _finish() {
    done = true;
    final won = fight.playerWon == true;
    final r = _Result()..won = won;
    if (mode == Mode.versus) {
      r.title = won ? 'Победил игрок 1' : 'Победил игрок 2';
      result = r;
      Sfx.play('win');
      return;
    }
    s.parries += fight.parries;
    s.crits += fight.crits;
    s.specials += fight.specials;
    s.dodges += fight.dodges;
    s.dealt += fight.dealt;
    final mult = const [0.8, 1.0, 1.5][s.difficulty];
    if (won) {
      s.wins++;
      if (mode == Mode.campaign) {
        final stars = fight.starsEarned();
        r.stars = stars;
        var base = opp.reward * mult * (1 + 0.1 * (stars - 1));
        final repeat = idx < s.defeated;
        if (repeat) base *= 0.35;
        r.coins = base.round();
        s.coins += r.coins;
        if (idx >= s.defeated) s.defeated = idx + 1;
        if (stars > s.stars[idx]) s.stars[idx] = stars;
        r.title = 'Победа!';
        r.note = repeat ? 'Повторный бой: награда 35%' : (opp.boss ? opp.outro : '');
      } else {
        r.coins = (opp.reward * mult).round();
        s.coins += r.coins;
        if (wave > s.arenaBest) s.arenaBest = wave;
        r.title = 'Волна $wave пройдена!';
        r.note = 'Здоровье восстановлено на 30%';
      }
      Sfx.play('win');
      Sfx.play('coin');
    } else {
      s.losses++;
      r.title = mode == Mode.arena ? 'Арена окончена' : 'Поражение';
      r.note = mode == Mode.arena
          ? 'Лучший результат: волна ${s.arenaBest}'
          : 'Прокачайся в лавке или смени уровень сложности.';
      Sfx.play('lose');
    }
    r.ach = claimAchievements(s);
    result = r;
    g.persist();
  }

  void _nextCampaign() {
    idx = min(idx + 1, opponents.length - 1);
    _setup();
  }

  void _nextWave() {
    arenaHp = min(1.0, fight.player.hp / fight.player.maxHp + 0.3);
    wave++;
    _setup();
  }

  void _quit() => Navigator.pop(context);

  // ───────── HUD ─────────
  Widget _bars(Fighter f, String name, Color col, bool right) {
    final al = right ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    Widget bar(double v, double h, Color c) => ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
              value: v.clamp(0.0, 1.0), minHeight: h, color: c, backgroundColor: Colors.black54),
        );
    return Expanded(
      child: Column(crossAxisAlignment: al, children: [
        Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 2),
        bar(f.hp / f.maxHp, 13, col),
        const SizedBox(height: 2),
        bar(f.energy / 100, 5, const Color(0xFF5CC8FF)),
        const SizedBox(height: 2),
        bar(f.rage / 100, 4, f.rage >= 100 ? Colors.white : const Color(0xFFFFA040)),
      ]),
    );
  }

  Widget _pips(int wins, int need) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < need; i++)
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < wins ? gold : Colors.white24,
                border: Border.all(color: Colors.white54, width: 1)),
          ),
      ]);

  Widget _hud() {
    final timer = fight.roundTime.clamp(0, 99).ceil();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _bars(fight.player, mode == Mode.versus ? 'Игрок 1' : 'Ты', const Color(0xFF4AE06A), false),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$timer', style: TextStyle(color: timer <= 10 ? Colors.redAccent : Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
            if (mode == Mode.arena)
              Text('Волна $wave', style: const TextStyle(color: gold, fontSize: 11, fontWeight: FontWeight.bold))
            else
              Row(mainAxisSize: MainAxisSize.min, children: [
                _pips(fight.pWins, fight.winsNeeded),
                const SizedBox(width: 6),
                _pips(fight.eWins, fight.winsNeeded),
              ]),
            InkResponse(
              onTap: () => setState(() => paused = true),
              child: const Icon(Icons.pause_circle, color: Colors.white70, size: 26),
            ),
          ]),
        ),
        _bars(fight.enemy, opp.name, opp.boss ? const Color(0xFFFFB040) : const Color(0xFFE04A4A), true),
      ]),
    );
  }

  // ───────── Кнопки управления ─────────
  Widget _btn(String icon, String label,
      {Act? act, VoidCallback? down, VoidCallback? up, double size = 54, Color? color, Pad? pad, bool dim = false, bool glow = false}) {
    final sc = s.btnScale;
    final col = color ?? Colors.white;
    final sz = size * sc;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) {
        if (act != null) (pad ?? pad1).queued = act;
        down?.call();
      },
      onPointerUp: (_) => up?.call(),
      onPointerCancel: (_) => up?.call(),
      child: Container(
        width: sz,
        height: sz,
        margin: const EdgeInsets.all(3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: col.withValues(alpha: dim ? 0.05 : (glow ? 0.45 : 0.16)),
          border: Border.all(color: col.withValues(alpha: dim ? 0.25 : (glow ? 1 : 0.65)), width: glow ? 3 : 2),
          boxShadow: glow ? [BoxShadow(color: col.withValues(alpha: 0.7), blurRadius: 14)] : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(icon, style: TextStyle(fontSize: 18 * sc, color: Colors.white.withValues(alpha: dim ? 0.4 : 1))),
              if (label.isNotEmpty)
                Text(label, maxLines: 1, style: TextStyle(color: Colors.white.withValues(alpha: dim ? 0.4 : 0.9), fontSize: 9 * sc, fontWeight: FontWeight.bold)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _moveRow(Pad p, {double size = 64}) => Row(mainAxisSize: MainAxisSize.min, children: [
        _btn('◀', '', size: size, down: () => p.input.move = -1, up: () { if (p.input.move < 0) p.input.move = 0; }),
        _btn('▶', '', size: size, down: () => p.input.move = 1, up: () { if (p.input.move > 0) p.input.move = 0; }),
      ]);

  Widget _singleControls() {
    final f = fight.player;
    final magicOk = f.magic.id != 'none' && f.energy >= f.magic.cost;
    final left = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        _btn('⤒', 'Прыжок', down: () => pad1.input.jump = true),
        _btn('💨', 'Уклон', act: Act.dodge, color: Colors.tealAccent),
      ]),
      _moveRow(pad1),
    ]);
    final right = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        _btn('🛡', 'Блок', color: Colors.lightBlueAccent, down: () => pad1.input.block = true, up: () => pad1.input.block = false),
        _btn('✨', 'Магия', act: Act.magic, color: Colors.purpleAccent, dim: !magicOk),
        _btn('⚡', 'Супер', act: Act.special, color: Colors.amber, dim: f.rage < 100, glow: f.rage >= 100),
      ]),
      Row(mainAxisSize: MainAxisSize.min, children: [
        _btn('👊', 'Кулак', act: Act.punch, size: 56),
        _btn('🦵', 'Нога', act: Act.kick, size: 56),
        _btn('⚔', f.weapon.name, act: Act.weapon, size: 76, color: Colors.redAccent),
      ]),
    ]);
    final lh = s.leftHanded;
    return Positioned(
      left: 6,
      right: 6,
      bottom: 4,
      child: SafeArea(
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: lh ? [right, left] : [left, right]),
      ),
    );
  }

  Widget _versusCluster(Pad p, Fighter f, bool mirror) {
    final magicOk = f.magic.id != 'none' && f.energy >= f.magic.cost;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        _btn('◀', '', size: 46, pad: p, down: () => p.input.move = -1, up: () { if (p.input.move < 0) p.input.move = 0; }),
        _btn('▶', '', size: 46, pad: p, down: () => p.input.move = 1, up: () { if (p.input.move > 0) p.input.move = 0; }),
        _btn('⤒', '', size: 46, pad: p, down: () => p.input.jump = true),
        _btn('🛡', '', size: 46, pad: p, color: Colors.lightBlueAccent, down: () => p.input.block = true, up: () => p.input.block = false),
      ]),
      Row(mainAxisSize: MainAxisSize.min, children: [
        _btn('👊', '', size: 46, act: Act.punch, pad: p),
        _btn('🦵', '', size: 46, act: Act.kick, pad: p),
        _btn('⚔', '', size: 46, act: Act.weapon, pad: p, color: Colors.redAccent),
        _btn('✨', '', size: 46, act: Act.magic, pad: p, color: Colors.purpleAccent, dim: !magicOk),
      ]),
      Row(mainAxisSize: MainAxisSize.min, children: [
        _btn('💨', '', size: 40, act: Act.dodge, pad: p, color: Colors.tealAccent),
        _btn('⚡', '', size: 40, act: Act.special, pad: p, color: Colors.amber, dim: f.rage < 100, glow: f.rage >= 100),
      ]),
    ]);
  }

  Widget _versusControls() => Positioned(
        left: 6,
        right: 6,
        bottom: 2,
        child: SafeArea(
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _versusCluster(pad1, fight.player, false),
            _versusCluster(pad2, fight.enemy, true),
          ]),
        ),
      );

  // ───────── Оверлеи ─────────
  Widget _banner(String text, {String? sub, Color color = Colors.white}) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(text,
              style: TextStyle(
                  color: color,
                  fontSize: 46,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                  shadows: const [Shadow(color: Colors.black, blurRadius: 12), Shadow(color: Colors.black, offset: Offset(2, 2))])),
          if (sub != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 16, fontStyle: FontStyle.italic, shadows: [Shadow(color: Colors.black, blurRadius: 6)])),
            ),
        ]),
      );

  Widget _overlay() {
    if (paused) return _pausePanel();
    if (result != null && fight.phase == Phase.matchEnd) return _resultPanel(result!);
    switch (fight.phase) {
      case Phase.intro:
        if (fight.phaseT > 0.6) {
          return _banner(mode == Mode.arena ? 'ВОЛНА $wave' : 'РАУНД ${fight.round}',
              sub: (fight.round == 1 && mode != Mode.versus && opp.intro.isNotEmpty) ? '${opp.name}: «${opp.intro}»' : null);
        }
        return _banner('БОЙ!', color: const Color(0xFFFF6A2A));
      case Phase.roundEnd:
        final ko = !fight.player.alive || !fight.enemy.alive;
        final pw = fight.roundWinnerIsPlayer == true;
        return _banner(ko ? 'НОКАУТ!' : 'ВРЕМЯ!',
            sub: mode == Mode.versus ? (pw ? 'Раунд за игроком 1' : 'Раунд за игроком 2') : (pw ? 'Раунд твой' : 'Раунд за противником'),
            color: pw ? gold : Colors.redAccent);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _panel(String title, List<Widget> children, {Color? color}) => Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: (color ?? Colors.white24).withValues(alpha: 0.7), width: 2),
          ),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: TextStyle(color: color ?? Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              ...children,
            ]),
          ),
        ),
      );

  Widget _pausePanel() => _panel('Пауза', [
        SwitchListTile(
          dense: true,
          title: const Text('Звук'),
          value: s.sound,
          onChanged: (v) {
            s.sound = v;
            g.persist();
            setState(() {});
          },
        ),
        SwitchListTile(
          dense: true,
          title: const Text('Вибрация'),
          value: s.vibrate,
          onChanged: (v) {
            s.vibrate = v;
            g.persist();
            setState(() {});
          },
        ),
        const SizedBox(height: 8),
        GBtn('Продолжить', () => setState(() => paused = false), icon: Icons.play_arrow, wide: true),
        const SizedBox(height: 8),
        GBtn('Выйти из боя', _quit, red: true, icon: Icons.exit_to_app, wide: true),
      ]);

  Widget _resultPanel(_Result r) {
    final col = r.won ? gold : Colors.redAccent;
    final children = <Widget>[];
    if (mode == Mode.campaign && r.won) children.add(Stars(r.stars, size: 34));
    if (r.coins > 0) {
      children.add(Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('+${r.coins} 🪙', style: const TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.bold)),
      ));
    }
    if (r.note.isNotEmpty) {
      children.add(Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(r.note, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
      ));
    }
    if (mode != Mode.versus) {
      children.add(Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
            'Нанесено урона: ${fight.dealt.round()} · макс. комбо: ${fight.maxCombo}${fight.crits > 0 ? ' · криты: ${fight.crits}' : ''}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white54, fontSize: 12)),
      ));
    }
    for (final a in r.ach) {
      children.add(Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text('🏆 ${a.name} +${a.reward} 🪙', style: const TextStyle(color: Colors.lightGreenAccent, fontWeight: FontWeight.bold)),
      ));
    }
    children.add(const SizedBox(height: 12));
    final btns = <Widget>[];
    switch (mode) {
      case Mode.campaign:
        if (r.won && idx < opponents.length - 1) {
          btns.add(GBtn('Дальше', _nextCampaign, icon: Icons.arrow_forward));
        } else if (!r.won) {
          btns.add(GBtn('Ещё раз', _setup, icon: Icons.refresh));
        } else {
          btns.add(GBtn('Реванш', _setup, icon: Icons.refresh));
        }
        btns.add(GBtn('К карте', _quit, red: true));
        break;
      case Mode.arena:
        if (r.won) {
          btns.add(GBtn('Следующая волна', _nextWave, icon: Icons.arrow_forward));
          btns.add(GBtn('Забрать и выйти', _quit, red: true));
        } else {
          btns.add(GBtn('Заново', () {
            wave = 1;
            arenaHp = 1.0;
            _setup();
          }, icon: Icons.refresh));
          btns.add(GBtn('Выйти', _quit, red: true));
        }
        break;
      case Mode.versus:
        btns.add(GBtn('Реванш', _setup, icon: Icons.refresh));
        btns.add(GBtn('Выход', _quit, red: true));
        break;
    }
    children.add(Wrap(spacing: 10, runSpacing: 8, alignment: WrapAlignment.center, children: btns));
    return _panel(r.title, children, color: col);
  }

  @override
  Widget build(BuildContext context) {
    final enemyCol = opp.color == 0 ? 0xFF0A0A0A : opp.color;
    final armor = armorById(s.armor);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !done) setState(() => paused = true);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(fit: StackFit.expand, children: [
          Positioned.fill(
              child: CustomPaint(
                  painter: FightPainter(fight, opp.act, clock,
                      mode == Mode.versus ? 0x00000000 : (armor.defense > 0 ? armor.color : 0x00000000),
                      enemyCol, opp.boss))),
          Positioned(top: 0, left: 0, right: 0, child: SafeArea(child: _hud())),
          if (fight.player.combo >= 2)
            Positioned(
              top: 70,
              left: 16,
              child: SafeArea(
                child: Text('${fight.player.combo} КОМБО',
                    style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.w900, shadows: [Shadow(color: Colors.black, blurRadius: 6)])),
              ),
            ),
          if (fight.enemy.combo >= 2 && mode == Mode.versus)
            Positioned(
              top: 70,
              right: 16,
              child: SafeArea(
                child: Text('${fight.enemy.combo} КОМБО',
                    style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.w900)),
              ),
            ),
          if (!done) (mode == Mode.versus ? _versusControls() : _singleControls()),
          _overlay(),
        ]),
      ),
    );
  }
}
