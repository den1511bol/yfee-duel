// Yfee Duel — звуки, музыка и вибрация. Любая ошибка звука игру не ломает.
// Разработчик: @yfeeeee
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'game/engine.dart';

class Sfx {
  Sfx._();
  static bool sound = true, vibrate = true;
  static final Map<String, AudioPool> _pools = {};
  static AudioPlayer? _music;
  static bool _ready = false;
  static bool _musicWanted = false;

  static const _names = {
    'hit': 5, 'heavy': 3, 'crit': 3, 'block': 3, 'parry': 2, 'swing': 4, 'jump': 2,
    'dodge': 2, 'magic': 3, 'special': 1, 'ko': 1, 'gong': 1, 'win': 1, 'lose': 1,
    'coin': 2, 'click': 3, 'buy': 1,
  };

  static Future<void> init() async {
    if (_ready) return;
    try {
      for (final e in _names.entries) {
        _pools[e.key] = await AudioPool.createFromAsset(
            path: 'audio/${e.key}.wav', maxPlayers: e.value, playerMode: PlayerMode.lowLatency);
      }
      _music = AudioPlayer();
      await _music!.setReleaseMode(ReleaseMode.loop);
      _ready = true;
      if (_musicWanted) await startMusic();
    } catch (_) {
      _ready = false;
    }
  }

  static void play(String name, {double volume = 1.0}) {
    if (!sound || !_ready) return;
    final p = _pools[name];
    if (p == null) return;
    try {
      p.start(volume: volume).catchError((_) => () async {});
    } catch (_) {}
  }

  static Future<void> startMusic() async {
    _musicWanted = true;
    if (!sound || !_ready) return;
    try {
      await _music?.setVolume(0.35);
      await _music?.play(AssetSource('audio/music.wav'));
    } catch (_) {}
  }

  static Future<void> stopMusic() async {
    _musicWanted = false;
    try {
      await _music?.stop();
    } catch (_) {}
  }

  static void applySettings(bool snd, bool vib) {
    sound = snd;
    vibrate = vib;
    if (!snd) {
      try {
        _music?.pause();
      } catch (_) {}
    } else if (_musicWanted) {
      startMusic();
    }
  }

  static void haptic(int kind) {
    if (!vibrate) return;
    try {
      switch (kind) {
        case 0:
          HapticFeedback.selectionClick();
          break;
        case 1:
          HapticFeedback.lightImpact();
          break;
        case 2:
          HapticFeedback.mediumImpact();
          break;
        default:
          HapticFeedback.heavyImpact();
      }
    } catch (_) {}
  }

  /// Озвучка событий боя.
  static void fightEvent(FightEvent e) {
    switch (e.kind) {
      case evHit:
        play('hit');
        if (e.onPlayer) haptic(1);
        break;
      case evCrit:
        play('crit');
        haptic(e.onPlayer ? 3 : 2);
        break;
      case evBlock:
        play('block');
        break;
      case evParry:
        play('parry');
        haptic(2);
        break;
      case evDodge:
        play('dodge', volume: 0.6);
        break;
      case evSpecial:
        play('special');
        haptic(3);
        break;
      case evMagic:
        play('magic');
        break;
      case evSwing:
        play('swing', volume: 0.5);
        break;
      case evJump:
        play('jump', volume: 0.4);
        break;
    }
  }
}
