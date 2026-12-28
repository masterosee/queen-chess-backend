import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/language_provider.dart';

class LanguageSelector extends StatefulWidget {
  const LanguageSelector({super.key});

  @override
  State<LanguageSelector> createState() => _LanguageSelectorState();
}

class _LanguageSelectorState extends State<LanguageSelector>
    with SingleTickerProviderStateMixin {
  bool _isOpen = false;
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  static const Map<String, List<Color>> _languageGradients = {
    'ht': [Color(0xFF00209F), Color(0xFFD21034)],
    'fr': [Color(0xFF0055A4), Color(0xFFEF4135)],
    'en': [Color(0xFF012169), Color(0xFFC8102E)],
    'es': [Color(0xFFC60B1E), Color(0xFFF1BF00)],
    'de': [Color(0xFF000000), Color(0xFFDD0000)],
    'zh': [Color(0xFFDE2910), Color(0xFFFFDE00)],
    'ar': [Color(0xFF007A3D), Color(0xFFCE1126)],
    'vi': [Color(0xFFDA251D), Color(0xFFFFCD00)],
    'ja': [Color(0xFFBC002D), Color(0xFFFFFFFF)],
    'ko': [Color(0xFF003478), Color(0xFFCD2E3A)],
    'it': [Color(0xFF009246), Color(0xFFCE2B37)],
    'pt': [Color(0xFF009C3B), Color(0xFFFFDF00)],
  };

  static const Map<String, Color> _shadowColors = {
    'ht': Color(0xFF00209F),
    'fr': Color(0xFF0055A4),
    'en': Color(0xFFC8102E),
    'es': Color(0xFFC60B1E),
    'de': Color(0xFFDD0000),
    'zh': Color(0xFFDE2910),
    'ar': Color(0xFF007A3D),
    'vi': Color(0xFFDA251D),
    'ja': Color(0xFFBC002D),
    'ko': Color(0xFF003478),
    'it': Color(0xFF009246),
    'pt': Color(0xFF009C3B),
  };

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation =
        CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _isOpen = !_isOpen);
    if (_isOpen) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  void _selectLanguage(BuildContext context, String code) {
    Provider.of<LanguageProvider>(context, listen: false).setLanguage(code);
    setState(() => _isOpen = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, provider, _) {
        final currentCode = provider.currentLanguage;
        final gradients =
            _languageGradients[currentCode] ?? _languageGradients['fr']!;
        final shadow = _shadowColors[currentCode] ?? _shadowColors['fr']!;

        return SizedBox(
          width: 150,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _MainButton(
                provider: provider,
                gradients: gradients,
                shadow: shadow,
                isOpen: _isOpen,
                onTap: _toggle,
              ),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      alignment: Alignment.topRight,
                      child: child,
                    ),
                  );
                },
                child: _isOpen
                    ? _DropdownPanel(
                        currentCode: currentCode,
                        languageGradients: _languageGradients,
                        onSelect: (code) => _selectLanguage(context, code),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MainButton extends StatelessWidget {
  final LanguageProvider provider;
  final List<Color> gradients;
  final Color shadow;
  final bool isOpen;
  final VoidCallback onTap;

  const _MainButton({
    required this.provider,
    required this.gradients,
    required this.shadow,
    required this.isOpen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isFrench = provider.currentLanguage == 'fr';

    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(25),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                gradient: isFrench ? null : LinearGradient(colors: gradients),
                color: isFrench ? Colors.white.withOpacity(0.08) : null,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: isFrench
                      ? Colors.white.withOpacity(0.35)
                      : gradients[0].withOpacity(0.6),
                  width: isFrench ? 1.5 : 2,
                ),
                boxShadow: isFrench
                    ? [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.08),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: shadow.withOpacity(0.45),
                          blurRadius: 16,
                          spreadRadius: 2,
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(provider.getLanguageFlag(),
                      style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 6),
                  Text(
                    _court(provider.currentLanguage),
                    style: TextStyle(
                      color: isFrench
                          ? Colors.white.withOpacity(0.90)
                          : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 300),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: isFrench
                          ? Colors.white.withOpacity(0.80)
                          : Colors.white,
                      size: 18,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DropdownPanel extends StatelessWidget {
  final String currentCode;
  final Map<String, List<Color>> languageGradients;
  final ValueChanged<String> onSelect;

  const _DropdownPanel({
    required this.currentCode,
    required this.languageGradients,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1a1a2e).withOpacity(0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFFD700).withOpacity(0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 350),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: LanguageProvider.availableLanguages.map((lang) {
                    final code = lang['code']!;
                    final isActive = code == currentCode;
                    final grads =
                        languageGradients[code] ?? languageGradients['fr']!;

                    return _LanguageItem(
                      code: code,
                      flag: lang['flag']!,
                      nativeName: lang['nativeName']!,
                      gradients: grads,
                      isActive: isActive,
                      onTap: () => onSelect(code),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageItem extends StatefulWidget {
  final String code;
  final String flag;
  final String nativeName;
  final List<Color> gradients;
  final bool isActive;
  final VoidCallback onTap;

  const _LanguageItem({
    required this.code,
    required this.flag,
    required this.nativeName,
    required this.gradients,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_LanguageItem> createState() => _LanguageItemState();
}

class _LanguageItemState extends State<_LanguageItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            gradient: widget.isActive || _hovered
                ? LinearGradient(colors: widget.gradients)
                : null,
            color: widget.isActive || _hovered ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: widget.isActive
                ? Border.all(
                    color: widget.gradients[0].withOpacity(0.7), width: 1.5)
                : Border.all(color: Colors.transparent, width: 1.5),
            boxShadow: widget.isActive
                ? [
                    BoxShadow(
                      color: widget.gradients[0].withOpacity(0.35),
                      blurRadius: 10,
                      spreadRadius: 1,
                    )
                  ]
                : [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.flag, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Text(
                _court(widget.code),
                style: TextStyle(
                  color: widget.isActive || _hovered
                      ? Colors.white
                      : Colors.white70,
                  fontWeight:
                      widget.isActive ? FontWeight.bold : FontWeight.normal,
                  fontSize: 14,
                ),
              ),
              if (widget.isActive) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check_circle_rounded,
                    color: Colors.white, size: 15),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Nom court d'une langue : Fr, Eng, Es, It, Pt...
String _court(String code) =>
    code == 'en' ? 'Eng' : code[0].toUpperCase() + code.substring(1);
