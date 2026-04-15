import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ColorTheme {
  final String name;
  final Color seedColor;
  final String id;

  ColorTheme({
    required this.name,
    required this.seedColor,
    required this.id,
  });
}

class ColorThemeProvider extends ChangeNotifier {
  static const String _colorThemeKey = 'app_color_theme';
  
  late SharedPreferences _prefs;
  late ColorTheme _currentTheme;
  bool _isInitialized = false;

  // Available color themes
  static final List<ColorTheme> availableThemes = [
    ColorTheme(name: 'Blue', seedColor: Colors.blue, id: 'blue'),
    ColorTheme(name: 'Purple', seedColor: Colors.purple, id: 'purple'),
    ColorTheme(name: 'Green', seedColor: Colors.green, id: 'green'),
    ColorTheme(name: 'Red', seedColor: Colors.red, id: 'red'),
    ColorTheme(name: 'Orange', seedColor: Colors.orange, id: 'orange'),
    ColorTheme(name: 'Teal', seedColor: Colors.teal, id: 'teal'),
    ColorTheme(name: 'Pink', seedColor: Colors.pink, id: 'pink'),
    ColorTheme(name: 'Indigo', seedColor: Colors.indigo, id: 'indigo'),
    ColorTheme(name: 'Cyan', seedColor: Colors.cyan, id: 'cyan'),
    ColorTheme(name: 'Amber', seedColor: Colors.amber, id: 'amber'),
    ColorTheme(name: 'Gray', seedColor: Colors.grey, id: 'gray'),
    ColorTheme(name: 'Light Gray', seedColor: Color(0xFFBDBDBD), id: 'lightgray'),
    ColorTheme(name: 'Light', seedColor: Color(0xFFF5F5F5), id: 'light'),
  ];

  ColorTheme get currentTheme => _currentTheme;
  bool get isInitialized => _isInitialized;
  List<ColorTheme> get themes => availableThemes;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final savedThemeId = _prefs.getString(_colorThemeKey);
    
    if (savedThemeId != null) {
      _currentTheme = availableThemes.firstWhere(
        (theme) => theme.id == savedThemeId,
        orElse: () => availableThemes[0],
      );
    } else {
      _currentTheme = availableThemes[0]; // Default to Blue
    }
    
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> setColorTheme(ColorTheme theme) async {
    _currentTheme = theme;
    await _prefs.setString(_colorThemeKey, theme.id);
    notifyListeners();
  }
}
