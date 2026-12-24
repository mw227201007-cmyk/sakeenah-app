import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistent local app state (theme, font scale, favorites, daily dhikr counters, tasbeeh).
class AppState extends ChangeNotifier {
  SharedPreferences? _prefs;

  bool isDarkMode = false;
  double textScale = 21.0; // Amiri reading font size in logical px (17..30)
  Set<String> favorites = {};
  Map<String, int> dhikrCounters = {};
  String _countersDate = '';

  // Tasbeeh state
  int tasbeehCount = 0;
  int tasbeehTotal = 0;
  int tasbeehTarget = 33; // 0 = open/unlimited
  String tasbeehPhrase = 'سُبْحَانَ اللَّهِ';
  List<String> customTasbeehPhrases = [];

  static const List<String> defaultTasbeehPhrases = [
    'سُبْحَانَ اللَّهِ',
    'الْحَمْدُ لِلَّهِ',
    'لَا إِلَهَ إِلَّا اللَّهُ',
    'اللَّهُ أَكْبَرُ',
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    'سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
  ];

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    isDarkMode = _prefs?.getBool('dark_mode') ?? false;
    textScale = _prefs?.getDouble('text_scale') ?? 21.0;
    favorites = (_prefs?.getStringList('favorites') ?? []).toSet();

    final savedDate = _prefs?.getString('counters_date') ?? '';
    final today = _todayString();
    _countersDate = today;
    if (savedDate == today) {
      final raw = _prefs?.getString('dhikr_counters');
      if (raw != null && raw.isNotEmpty) {
        final decoded = json.decode(raw) as Map<String, dynamic>;
        dhikrCounters = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
      }
    } else {
      dhikrCounters = {};
      await _prefs?.setString('counters_date', today);
      await _prefs?.setString('dhikr_counters', '{}');
    }

    tasbeehCount = _prefs?.getInt('tasbeeh_count') ?? 0;
    tasbeehTotal = _prefs?.getInt('tasbeeh_total') ?? 0;
    tasbeehTarget = _prefs?.getInt('tasbeeh_target') ?? 33;
    tasbeehPhrase = _prefs?.getString('tasbeeh_phrase') ?? defaultTasbeehPhrases.first;
    customTasbeehPhrases = _prefs?.getStringList('custom_tasbeeh') ?? [];
    notifyListeners();
  }

  void toggleDarkMode() {
    isDarkMode = !isDarkMode;
    _prefs?.setBool('dark_mode', isDarkMode);
    notifyListeners();
  }

  void setTextScale(double value) {
    textScale = value.clamp(16.0, 32.0);
    _prefs?.setDouble('text_scale', textScale);
    notifyListeners();
  }

  bool isFavorite(String key) => favorites.contains(key);

  void toggleFavorite(String key) {
    if (favorites.contains(key)) {
      favorites.remove(key);
    } else {
      favorites.add(key);
    }
    _prefs?.setStringList('favorites', favorites.toList());
    notifyListeners();
  }

  int getDhikrCount(String key) {
    _ensureToday();
    return dhikrCounters[key] ?? 0;
  }

  void incrementDhikr(String key, int maxCount) {
    _ensureToday();
    final current = dhikrCounters[key] ?? 0;
    if (current < maxCount) {
      dhikrCounters[key] = current + 1;
      _saveCounters();
      notifyListeners();
    }
  }

  void resetDhikrCategory(Iterable<String> keys) {
    for (final k in keys) {
      dhikrCounters.remove(k);
    }
    _saveCounters();
    notifyListeners();
  }

  void _ensureToday() {
    final today = _todayString();
    if (_countersDate != today) {
      _countersDate = today;
      dhikrCounters = {};
      _prefs?.setString('counters_date', today);
      _saveCounters();
    }
  }

  void _saveCounters() {
    _prefs?.setString('dhikr_counters', json.encode(dhikrCounters));
  }

  // Tasbeeh actions
  void incrementTasbeeh() {
    tasbeehCount++;
    tasbeehTotal++;
    _prefs?.setInt('tasbeeh_count', tasbeehCount);
    _prefs?.setInt('tasbeeh_total', tasbeehTotal);
    notifyListeners();
  }

  void resetTasbeeh() {
    tasbeehCount = 0;
    _prefs?.setInt('tasbeeh_count', 0);
    notifyListeners();
  }

  void resetTasbeehTotal() {
    tasbeehCount = 0;
    tasbeehTotal = 0;
    _prefs?.setInt('tasbeeh_count', 0);
    _prefs?.setInt('tasbeeh_total', 0);
    notifyListeners();
  }

  void setTasbeehTarget(int target) {
    tasbeehTarget = target;
    _prefs?.setInt('tasbeeh_target', target);
    notifyListeners();
  }

  void setTasbeehPhrase(String phrase) {
    tasbeehPhrase = phrase;
    tasbeehCount = 0;
    _prefs?.setString('tasbeeh_phrase', phrase);
    _prefs?.setInt('tasbeeh_count', 0);
    notifyListeners();
  }

  void addCustomTasbeehPhrase(String phrase) {
    final cleaned = phrase.trim();
    if (cleaned.isEmpty) return;
    if (!customTasbeehPhrases.contains(cleaned) &&
        !defaultTasbeehPhrases.contains(cleaned)) {
      customTasbeehPhrases.add(cleaned);
      _prefs?.setStringList('custom_tasbeeh', customTasbeehPhrases);
    }
    setTasbeehPhrase(cleaned);
  }
}
