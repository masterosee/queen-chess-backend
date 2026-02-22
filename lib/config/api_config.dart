class ApiConfig {
  static const String _productionUrl = 'https://chessmeta.pythonanywhere.com';
  static const String _developmentUrl = 'http://127.0.0.1:8000'; // ← CHANGE ICI

  // 🔥 CHANGEZ ICI : false pour tester en LOCAL, true pour PRODUCTION
  static bool get isProduction {
    return true; // ← Mets false pour tester en LOCAL
  }

  static String get baseUrl {
    return isProduction ? _productionUrl : _developmentUrl;
  }

  static String get wsBaseUrl {
    if (isProduction) {
      return _productionUrl.replaceFirst('https://', 'wss://');
    } else {
      return 'ws://127.0.0.1:8000'; // ✅ TON SERVEUR LOCAL
    }
  }

  // 🆕 Game URLs
  static String get gameApiUrl => '$baseUrl/api/game';
  static String get profileApiUrl => '$baseUrl/api/game/profiles';
  static String get aiApiUrl => '$baseUrl/api/game/ai-move';

  // Auth URLs
  static String get authApiUrl => '$baseUrl/api/auth';
  static String get registerUrl => '$authApiUrl/register/';
  static String get loginUrl => '$authApiUrl/login/';
  static String get meUrl => '$authApiUrl/me/';
  static String get refreshTokenUrl => '$authApiUrl/token/refresh/';

  // Payment URLs
  static String get paymentsInitiateUrl => '$baseUrl/auth/payments/initiate/';
  static String get paymentsHistoryUrl => '$baseUrl/auth/payments/history/';

  // Helper methods
  static String getAvatarUrl(String avatarPath) {
    if (avatarPath.startsWith('http')) {
      return avatarPath;
    }
    return baseUrl + avatarPath;
  }

  static String getGameWebSocketUrl(String gameId, String playerId) {
    return '$wsBaseUrl/ws/game/$gameId/'; // ✅ BON (sans ?player_id)
  }

  // Configuration
  static const Duration timeout = Duration(seconds: 30);
}
