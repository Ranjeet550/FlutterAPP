import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FontSizeProvider extends ChangeNotifier {
  static const String _fontSizeKey = 'app_font_size_scale';
  static const double _minFontSize = 0.8;
  static const double _maxFontSize = 1.5;
  static const double _defaultFontSize = 1.0;

  late SharedPreferences _prefs;
  double _fontSizeScale = _defaultFontSize;
  bool _isInitialized = false;

  double get fontSizeScale => _fontSizeScale;
  bool get isInitialized => _isInitialized;
  double get minFontSize => _minFontSize;
  double get maxFontSize => _maxFontSize;

  // Get scaled font sizes
  double get displayLarge => 57 * _fontSizeScale;
  double get displayMedium => 45 * _fontSizeScale;
  double get displaySmall => 36 * _fontSizeScale;
  double get headlineLarge => 32 * _fontSizeScale;
  double get headlineMedium => 28 * _fontSizeScale;
  double get headlineSmall => 24 * _fontSizeScale;
  double get titleLarge => 22 * _fontSizeScale;
  double get titleMedium => 16 * _fontSizeScale;
  double get titleSmall => 14 * _fontSizeScale;
  double get bodyLarge => 16 * _fontSizeScale;
  double get bodyMedium => 14 * _fontSizeScale;
  double get bodySmall => 12 * _fontSizeScale;
  double get labelLarge => 14 * _fontSizeScale;
  double get labelMedium => 12 * _fontSizeScale;
  double get labelSmall => 11 * _fontSizeScale;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final savedFontSize = _prefs.getDouble(_fontSizeKey);

    if (savedFontSize != null) {
      _fontSizeScale = savedFontSize.clamp(_minFontSize, _maxFontSize);
    } else {
      _fontSizeScale = _defaultFontSize;
    }

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> setFontSizeScale(double scale) async {
    final clampedScale = scale.clamp(_minFontSize, _maxFontSize);
    _fontSizeScale = clampedScale;
    await _prefs.setDouble(_fontSizeKey, clampedScale);
    notifyListeners();
  }

  Future<void> increaseFontSize() async {
    final newScale = (_fontSizeScale + 0.1).clamp(_minFontSize, _maxFontSize);
    await setFontSizeScale(newScale);
  }

  Future<void> decreaseFontSize() async {
    final newScale = (_fontSizeScale - 0.1).clamp(_minFontSize, _maxFontSize);
    await setFontSizeScale(newScale);
  }

  Future<void> resetFontSize() async {
    await setFontSizeScale(_defaultFontSize);
  }

  String getFontSizeLabel() {
    if (_fontSizeScale < 0.9) return 'Small';
    if (_fontSizeScale > 1.1) return 'Large';
    return 'Normal';
  }
}
