import 'package:flutter/material.dart';
import 'game_board.dart';

class HaitiThemeButton extends StatefulWidget {
  const HaitiThemeButton({super.key});
  @override
  State<HaitiThemeButton> createState() => _HaitiThemeButtonState();
}

class _HaitiThemeButtonState extends State<HaitiThemeButton> {
  late bool _on = GameBoard.theme == 'haiti';

  void _toggle() {
    setState(() => _on = !_on);
    GameBoard.setTheme(_on ? 'haiti' : 'default');
  }

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF1E5BFF);
    const red = Color(0xFFFF2D55);
    const glowBlue = Color(0xFF40C4FF);
    const glowDeep = Color(0xFF2979FF);
    final glow = _on ? 0.9 : 0.55;
    return Tooltip(
      message: 'Haitian flag',
      waitDuration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: blue,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: glowBlue.withOpacity(0.7), blurRadius: 10),
        ],
      ),
      textStyle: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      child: GestureDetector(
        onTap: _toggle,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 60,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: _on ? glowBlue : Colors.white.withOpacity(0.6),
                width: _on ? 2.5 : 1.5,
              ),
              boxShadow: [
                BoxShadow(color: (_on ? glowBlue : blue).withOpacity(glow), blurRadius: _on ? 18 : 9, offset: const Offset(0, -3)),
                BoxShadow(color: (_on ? glowDeep : red).withOpacity(glow), blurRadius: _on ? 18 : 9, offset: const Offset(0, 3)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset('assets/images/haiti_flag.png', fit: BoxFit.cover),
            ),
          ),
        ),
      ),
    );
  }
}