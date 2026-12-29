import 'dart:ui';
import 'package:flutter/material.dart';

const Color vertVerre = Color(0xFF28CC0F);
const Color couleurVerre = Color(0xB31B1C1F);
const RoundedRectangleBorder formeVerre = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(20)),
  side: BorderSide(color: Color(0x6639FF14), width: 1.5),
);

/// Flou « verre » et textes verts, identiques dans toutes les fenêtres.
class Verre extends StatelessWidget {
  final Widget child;
  const Verre({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
      child: Theme(
        data: base.copyWith(
          textTheme: base.textTheme.apply(bodyColor: vertVerre, displayColor: vertVerre),
          textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: vertVerre)),
          listTileTheme: const ListTileThemeData(textColor: vertVerre, iconColor: vertVerre),
        ),
        child: child,
      ),
    );
  }
}
