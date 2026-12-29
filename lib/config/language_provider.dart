import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  String _currentLanguage = 'fr';
  static String courant = 'fr';

  String get currentLanguage => _currentLanguage;

  LanguageProvider() {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    _currentLanguage = prefs.getString('language') ?? 'fr';
    courant = _currentLanguage;
    notifyListeners();
  }

  Future<void> setLanguage(String languageCode) async {
    if (_currentLanguage != languageCode) {
      _currentLanguage = languageCode;
      courant = languageCode;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language', languageCode);
      notifyListeners();
    }
  }

  String getLanguageName() {
    switch (_currentLanguage) {
      case 'ht':
        return 'Kreyòl';
      case 'en':
        return 'English';
      case 'es':
        return 'Español';
      case 'de':
        return 'Deutsch';
      case 'zh':
        return '中文';
      case 'ar':
        return 'العربية';
      case 'vi':
        return 'Tiếng Việt';
      case 'ja':
        return '日本語';
      case 'ko':
        return '한국어';
      case 'it':
        return 'Italiano';
      case 'pt':
        return 'Português';
      case 'fr':
      default:
        return 'Français';
    }
  }

  String getLanguageFlag() {
    switch (_currentLanguage) {
      case 'ht':
        return '🇭🇹';
      case 'en':
        return '🇬🇧';
      case 'es':
        return '🇪🇸';
      case 'de':
        return '🇩🇪';
      case 'zh':
        return '🇨🇳';
      case 'ar':
        return '🇸🇦';
      case 'vi':
        return '🇻🇳';
      case 'ja':
        return '🇯🇵';
      case 'ko':
        return '🇰🇷';
      case 'it':
        return '🇮🇹';
      case 'pt':
        return '🇧🇷';
      case 'fr':
      default:
        return '🇫🇷';
    }
  }

  static const List<Map<String, String>> availableLanguages = [
    {
      'code': 'ht',
      'name': 'Kreyòl',
      'flag': '🇭🇹',
      'nativeName': 'Kreyòl Ayisyen'
    },
    {
      'code': 'fr',
      'name': 'Français',
      'flag': '🇫🇷',
      'nativeName': 'Français'
    },
    {'code': 'en', 'name': 'English', 'flag': '🇬🇧', 'nativeName': 'English'},
    {'code': 'es', 'name': 'Español', 'flag': '🇪🇸', 'nativeName': 'Español'},
    {'code': 'it', 'name': 'Italian', 'flag': '🇮🇹', 'nativeName': 'Italiano'},
    {'code': 'pt', 'name': 'Portuguese', 'flag': '🇧🇷', 'nativeName': 'Português'},
    {'code': 'de', 'name': 'Deutsch', 'flag': '🇩🇪', 'nativeName': 'Deutsch'},
    {'code': 'zh', 'name': 'Chinese', 'flag': '🇨🇳', 'nativeName': '中文'},
    {'code': 'ar', 'name': 'Arabic', 'flag': '🇸🇦', 'nativeName': 'العربية'},
    {
      'code': 'vi',
      'name': 'Vietnamese',
      'flag': '🇻🇳',
      'nativeName': 'Tiếng Việt'
    },
    {'code': 'ja', 'name': 'Japanese', 'flag': '🇯🇵', 'nativeName': '日本語'},
    {'code': 'ko', 'name': 'Korean', 'flag': '🇰🇷', 'nativeName': '한국어'},
  ];
}
