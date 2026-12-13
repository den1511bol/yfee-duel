// Yfee Duel — общее состояние и виджеты. Разработчик: @yfeeeee
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../audio.dart';
import '../game/models.dart';

const kSaveKey = 'yfee_duel_save_v2';

/// Состояние игры: сохранение + запись на устройство.
class Game extends ChangeNotifier {
  final SharedPreferences prefs;
  Save save;
  Game(this.prefs, this.save) {
    Sfx.applySettings(save.sound, save.vibrate);
  }

  Future<void> persist() async {
    try {
      await prefs.setString(kSaveKey, save.encode());
    } catch (_) {}
    Sfx.applySettings(save.sound, save.vibrate);
    notifyListeners();
  }

  Future<void> reset() async {
    save = Save(sound: save.sound, vibrate: save.vibrate);
    await persist();
  }
}

const gold = Color(0xFFFFC94A);
const ember = Color(0xFFFF6A2A);

class Backdrop extends StatelessWidget {
  final Widget child;
  const Backdrop({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1B1030), Color(0xFF0A0610)]),
        ),
        child: child,
      );
}

class CoinChip extends StatelessWidget {
  final int coins;
  const CoinChip(this.coins, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: Colors.black45,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: gold.withValues(alpha: 0.6))),
        child: Text('🪙 $coins', style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 16)),
      );
}

/// Зелёная — принять/купить, красная — отмена/отклонить.
class GBtn extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final bool red;
  final IconData? icon;
  final bool wide;
  const GBtn(this.text, this.onTap, {super.key, this.red = false, this.icon, this.wide = false});
  @override
  Widget build(BuildContext context) {
    final col = red ? const Color(0xFFC62828) : const Color(0xFF2E9E4F);
    return SizedBox(
      width: wide ? double.infinity : null,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
            backgroundColor: col,
            disabledBackgroundColor: Colors.white12,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
        onPressed: onTap == null
            ? null
            : () {
                Sfx.play('click');
                onTap!();
              },
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 18),
        label: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class Stars extends StatelessWidget {
  final int n;
  final double size;
  const Stars(this.n, {super.key, this.size = 18});
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(i < n ? Icons.star : Icons.star_border, size: size, color: i < n ? gold : Colors.white30),
        ],
      );
}

String styleName(int s) => const ['Универсал', 'Натиск', 'Защитник', 'Маг', 'Плут'][s.clamp(0, 4)];
String styleHint(int s) => const [
      'Атакует и защищается поровну.',
      'Лезет в ближний бой без остановки.',
      'Часто блокирует. Бей серией и парируй.',
      'Держит дистанцию и стреляет магией. Сократи дистанцию.',
      'Уклоняется и прыгает. Не бей вслепую.',
    ][s.clamp(0, 4)];
