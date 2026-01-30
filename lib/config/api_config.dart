class ApiConfig {
  static const String _productionUrl =
      'https://queen-chess-backend.onrender.com';
  static const String _developmentUrl = 'https://queen-chess-backend.onrender.com';

  // 🔥 CHANGEZ ICI : false pour tester en LOCAL, true pour RENDER
  static bool get isProduction {
    return true; // ← Mettre false pour tester en LOCAL
  }

  static String get baseUrl {
    return isProduction ? _productionUrl : _developmentUrl;
  }

  static String get wsBaseUrl {
    if (isProduction) {
      return _productionUrl.replaceFirst('https://', 'wss://');
    } else {
      return 'wss://queen-chess-backend.onrender.com';
    }
  }

  // 🆕 CORRECTIONS DES URLs
  static String get gameApiUrl => baseUrl + '/api/game';
  static String get profileApiUrl => baseUrl + '/api/game/profiles';
  static String get aiApiUrl => baseUrl + '/api/game/ai-move';

  static String getAvatarUrl(String avatarPath) {
    if (avatarPath.startsWith('http')) {
      return avatarPath;
    }
    return baseUrl + avatarPath;
  }

  static String getGameWebSocketUrl(String gameId, String playerId) {
    return wsBaseUrl + '/ws/game/' + gameId + '/?player_id=' + playerId;
  }
}
