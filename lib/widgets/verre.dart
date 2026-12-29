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
  final bool flou;
  const Verre({super.key, required this.child, this.flou = true});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final contenu = Theme(
      
        data: base.copyWith(
          textTheme: base.textTheme.apply(bodyColor: vertVerre, displayColor: vertVerre),
          textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: vertVerre)),
          listTileTheme: const ListTileThemeData(textColor: vertVerre, iconColor: vertVerre),
        ),
        child: child,
      );
    if (!flou) return contenu;
    return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6), child: contenu);
  }
}

/// Fenêtre que l'on peut faire glisser avec la souris ou le doigt.
class Deplacable extends StatefulWidget {
  final Widget child;
  const Deplacable({super.key, required this.child});

  @override
  State<Deplacable> createState() => _DeplacableState();
}

class _DeplacableState extends State<Deplacable> {
  Offset _position = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final ecran = MediaQuery.of(context).size;
    return GestureDetector(
      onPanUpdate: (d) => setState(() {
        final p = _position + d.delta;
        // la fenêtre reste toujours attrapable
        _position = Offset(
          p.dx.clamp(-ecran.width / 2 + 40, ecran.width / 2 - 40).toDouble(),
          p.dy.clamp(-ecran.height / 2 + 40, ecran.height / 2 - 40).toDouble(),
        );
      }),
      child: Transform.translate(
        offset: _position,
        child: widget.child,
      ),
    );
  }
}
