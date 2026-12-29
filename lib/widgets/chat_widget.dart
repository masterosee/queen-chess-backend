import '../config/textes.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ChatMessage {
  final int id;
  final int playerId;
  final String username;
  final String avatarColor;
  final String avatarInitials;
  final String message;
  final DateTime timestamp;
  final bool isSystem;

  ChatMessage({
    required this.id,
    required this.playerId,
    required this.username,
    required this.avatarColor,
    required this.avatarInitials,
    required this.message,
    required this.timestamp,
    this.isSystem = false,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] ?? 0,
      playerId: json['player_id'] ?? 0,
      username: json['username'] ?? 'Anonyme',
      avatarColor: json['avatar_color'] ?? '#6A11CB',
      avatarInitials: json['avatar_initials'] ?? '??',
      message: json['message'] ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      isSystem: json['is_system'] ?? false,
    );
  }
}

// ── Couleurs du thème chat ────────────────────────────────────────────
const _kNeonGreen = Color(0xFF39FF14); // vert fluo principal
const _kNeonDim = Color(0xFF28CC0F); // vert fluo atténué
const _kBgDark = Color(0x590D0D1A); // fond principal très sombre
const _kBgCard = Color(0x66161628); // fond des bulles adversaire
const _kBgMe = Color(0x731B1040); // fond des bulles « moi »
const _kBorder = Color(0xFF39FF1440); // bordure verte semi-transparente
// ─────────────────────────────────────────────────────────────────────

class ChatWidget extends StatefulWidget {
  final int currentPlayerId;
  final List<ChatMessage> messages;
  final Function(String) onSendMessage;
  final String? typingUsername;

  const ChatWidget({
    super.key,
    required this.currentPlayerId,
    required this.messages,
    required this.onSendMessage,
    this.typingUsername,
  });

  @override
  State<ChatWidget> createState() => _ChatWidgetState();
}

class _ChatWidgetState extends State<ChatWidget> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void didUpdateWidget(ChatWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.messages.length != oldWidget.messages.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    widget.onSendMessage(text);
    _messageController.clear();
  }

  Color _parseColor(String colorHex) {
    try {
      return Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
    } catch (e) {
      return Colors.deepPurple;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kBgDark,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: _kNeonGreen.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _kNeonGreen.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── En-tête ────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _kNeonGreen.withOpacity(0.08),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
              border: Border(
                bottom: BorderSide(
                  color: _kNeonGreen.withOpacity(0.3),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble, color: _kNeonGreen, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Chat',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _kNeonGreen,
                    shadows: [Shadow(color: _kNeonGreen, blurRadius: 8)],
                  ),
                ),
                const Spacer(),
                Text(
                  '${widget.messages.length} messages',
                  style: TextStyle(
                    fontSize: 12,
                    color: _kNeonGreen.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),

          // ── Liste des messages ──────────────────────────────────────
          Expanded(
            child: widget.messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_outlined,
                            size: 64, color: _kNeonGreen.withOpacity(0.25)),
                        const SizedBox(height: 16),
                        Text(
                          'Aucun message',
                          style: TextStyle(
                            color: _kNeonGreen.withOpacity(0.6),
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Commencez la conversation !',
                          style: TextStyle(
                            color: _kNeonGreen.withOpacity(0.4),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: widget.messages.length,
                    itemBuilder: (context, index) {
                      final msg = widget.messages[index];
                      final isMe = msg.playerId == widget.currentPlayerId;
                      return _buildMessageBubble(msg, isMe);
                    },
                  ),
          ),

          // ── Indicateur de frappe ────────────────────────────────────
          if (widget.typingUsername != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Text(
                    '${widget.typingUsername} ${tx('est en train d\'écrire')}',
                    style: TextStyle(
                      fontSize: 12,
                      color: _kNeonGreen.withOpacity(0.7),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(_kNeonGreen),
                    ),
                  ),
                ],
              ),
            ),

          // ── Zone de saisie ──────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _kBgCard,
              border: Border(
                top: BorderSide(
                  color: _kNeonGreen.withOpacity(0.3),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: const TextStyle(
                      color: _kNeonGreen,
                      fontSize: 14,
                    ),
                    cursorColor: _kNeonGreen,
                    decoration: InputDecoration(
                      hintText: 'Tapez votre message...',
                      hintStyle: TextStyle(
                        color: _kNeonGreen.withOpacity(0.35),
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: _kBgDark,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide(
                          color: _kNeonGreen.withOpacity(0.3),
                          width: 1.5,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: const BorderSide(
                          color: _kNeonGreen,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                    maxLength: 500,
                    buildCounter: (context,
                            {required currentLength,
                            required isFocused,
                            maxLength}) =>
                        null,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: _kNeonGreen.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: _kNeonGreen, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: _kNeonGreen.withOpacity(0.4),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: _kNeonGreen),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, bool isMe) {
    // ── Message système ─────────────────────────────────────────────
    if (msg.isSystem) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _kNeonGreen.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _kNeonGreen.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Text(
            msg.message,
            style: TextStyle(
              fontSize: 12,
              color: _kNeonGreen.withOpacity(0.8),
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }

    // ── Bulle normale ───────────────────────────────────────────────
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar adversaire
          if (!isMe) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: _parseColor(msg.avatarColor),
              child: Text(
                msg.avatarInitials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],

          // Contenu
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                // Nom de l'adversaire
                if (!isMe)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 4),
                    child: Text(
                      msg.username,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _kNeonGreen,
                        shadows: [Shadow(color: _kNeonGreen, blurRadius: 6)],
                      ),
                    ),
                  ),

                // Bulle
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isMe ? _kBgMe : _kBgCard,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isMe ? 16 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 16),
                    ),
                    border: Border.all(
                      color: isMe
                          ? _kNeonGreen.withOpacity(0.5)
                          : _kNeonGreen.withOpacity(0.25),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _kNeonGreen.withOpacity(isMe ? 0.15 : 0.08),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Text(
                    msg.message,
                    style: TextStyle(
                      color: isMe ? _kNeonGreen : _kNeonDim,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      shadows: [
                        Shadow(
                          color: isMe
                              ? _kNeonGreen.withOpacity(0.6)
                              : _kNeonGreen.withOpacity(0.3),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),

                // Horodatage
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 8, right: 8),
                  child: Text(
                    DateFormat('HH:mm').format(msg.timestamp),
                    style: TextStyle(
                      fontSize: 10,
                      color: _kNeonGreen.withOpacity(0.4),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Avatar « moi »
          if (isMe) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: _parseColor(msg.avatarColor),
              child: Text(
                msg.avatarInitials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
