class ApiConfig {
  static const String _productionUrl =
      'https://queen-chess-backend.onrender.com';
  static const String _developmentUrl = 'http://127.0.0.1:8000';

  // 🔥 CORRECTION : Forcer le mode production
  static bool get isProduction {
    return true; // ← Toujours utiliser Render
  }

  static String get baseUrl {
    return isProduction ? _productionUrl : _developmentUrl;
  }

  static String get wsBaseUrl {
    if (isProduction) {
      return _productionUrl.replaceFirst('https://', 'wss://');
    } else {
      return 'ws://127.0.0.1:8000';
    }
  }

  static String get gameApiUrl => baseUrl + '/api/game';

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
