import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/widgets.dart';

int _counter = 0;

/// Affiche web/board3d.html dans un iframe et dialogue avec lui par messages.
class Board3DView extends StatefulWidget {
  final String stateJson;
  final void Function(String from, String to) onMove;
  final double size;

  /// Largeur de la zone 3D (par defaut : carree). Une zone large agrandit le plateau.
  final double? width;
  final VoidCallback? onToggle;

  /// Vrai quand la partie est finie : la 3D laisse alors passer les clics.
  final bool blocked;

  const Board3DView({
    super.key,
    required this.stateJson,
    required this.onMove,
    required this.size,
    this.width,
    this.onToggle,
    this.blocked = false,
  });

  @override
  State<Board3DView> createState() => _Board3DViewState();
}

class _Board3DViewState extends State<Board3DView> {
  late final String _viewType;
  html.IFrameElement? _iframe;
  StreamSubscription<html.MessageEvent>? _sub;
  Timer? _timer;
  bool _ready = false;
  String _lastSent = '';
  String _lastPointer = '';

  @override
  void initState() {
    super.initState();
    _viewType = 'board3d-iframe-${_counter++}';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final frame = html.IFrameElement()
        ..src = 'board3d.html?v=2'
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.backgroundColor = 'transparent';
      _iframe = frame;
      return frame;
    });
    _sub = html.window.onMessage.listen(_onMessage);
    // Un iframe capte tous les clics, meme sous une fenetre de dialogue Flutter :
    // on le rend "transparent aux clics" tant qu'une fenetre est ouverte.
    _timer = Timer.periodic(const Duration(milliseconds: 150), (_) => _syncPointer());
  }

  void _syncPointer() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    final active = (route?.isCurrent ?? true) && !widget.blocked;
    final value = active ? 'auto' : 'none';
    if (value != _lastPointer) {
      _lastPointer = value;
      _iframe?.style.setProperty('pointer-events', value);
    }
  }

  void _onMessage(html.MessageEvent event) {
    try {
      final data = event.data;
      if (data is! String) return;
      final msg = jsonDecode(data);
      if (msg is! Map || msg['source'] != 'board3d') return;
      if (msg['type'] == 'ready') {
        _ready = true;
        _lastPointer = '';
        _syncPointer();
        _push(force: true);
      } else if (msg['type'] == 'move') {
        widget.onMove('${msg['from']}', '${msg['to']}');
      } else if (msg['type'] == 'toggle') {
        widget.onToggle?.call();
      }
    } catch (_) {}
  }

  void _push({bool force = false}) {
    if (!_ready) return;
    if (!force && widget.stateJson == _lastSent) return;
    _lastSent = widget.stateJson;
    _iframe?.contentWindow?.postMessage(widget.stateJson, '*');
  }

  @override
  void didUpdateWidget(covariant Board3DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPointer();
    _push();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width ?? widget.size,
      height: widget.size,
      child: HtmlElementView(viewType: _viewType),
    );
  }
}

void setBoard3DTheme(String key) {
  html.window.localStorage['chess_theme'] = key;
}

String getBoard3DTheme() => html.window.localStorage['chess_theme'] ?? 'default';
