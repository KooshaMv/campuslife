import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError('prefs not loaded'));

class Settings {
  final ThemeMode themeMode;
  final Locale locale;
  final bool onboarded;
  final String? pinHash;
  final bool biometric;
  final bool notifications;
  final int reminderMinutes;
  final String studentName, major, faculty, studentNumber;
  final List<String> log; // local notification history (e.g. backups)

  const Settings({
    this.themeMode = ThemeMode.system, this.locale = const Locale('fa'), this.onboarded = false, this.pinHash,
    this.biometric = false, this.notifications = true, this.reminderMinutes = 30, this.studentName = '',
    this.major = '', this.faculty = '', this.studentNumber = '', this.log = const [],
  });

  bool get isFa => locale.languageCode == 'fa';
  bool get hasPin => pinHash != null;

  Settings copyWith({
    ThemeMode? themeMode, Locale? locale, bool? onboarded, String? pinHash, bool clearPin = false, bool? biometric,
    bool? notifications, int? reminderMinutes, String? studentName, String? major, String? faculty, String? studentNumber,
    List<String>? log,
  }) =>
      Settings(
        themeMode: themeMode ?? this.themeMode, locale: locale ?? this.locale, onboarded: onboarded ?? this.onboarded,
        pinHash: clearPin ? null : (pinHash ?? this.pinHash), biometric: clearPin ? false : (biometric ?? this.biometric),
        notifications: notifications ?? this.notifications, reminderMinutes: reminderMinutes ?? this.reminderMinutes,
        studentName: studentName ?? this.studentName, major: major ?? this.major, faculty: faculty ?? this.faculty,
        studentNumber: studentNumber ?? this.studentNumber, log: log ?? this.log,
      );

  Map<String, Object?> toJson() => {
        'theme': themeMode.index, 'locale': locale.languageCode, 'onboarded': onboarded, 'pin': pinHash, 'bio': biometric,
        'notif': notifications, 'remind': reminderMinutes, 'name': studentName, 'major': major, 'faculty': faculty,
        'number': studentNumber, 'log': log,
      };

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        themeMode: ThemeMode.values[j['theme'] as int? ?? 0], locale: Locale(j['locale'] as String? ?? 'fa'),
        onboarded: j['onboarded'] as bool? ?? false, pinHash: j['pin'] as String?, biometric: j['bio'] as bool? ?? false,
        notifications: j['notif'] as bool? ?? true, reminderMinutes: j['remind'] as int? ?? 30,
        studentName: j['name'] as String? ?? '', major: j['major'] as String? ?? '', faculty: j['faculty'] as String? ?? '',
        studentNumber: j['number'] as String? ?? '', log: (j['log'] as List?)?.cast<String>() ?? const [],
      );
}

String hashPin(String pin) => sha256.convert(utf8.encode('campuslife:$pin')).toString();

final settingsProvider = NotifierProvider<SettingsController, Settings>(SettingsController.new);

class SettingsController extends Notifier<Settings> {
  static const _key = 'settings_v1';
  SharedPreferences get _p => ref.read(prefsProvider);

  @override
  Settings build() {
    final raw = _p.getString(_key);
    return raw == null ? const Settings() : Settings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  void _save(Settings s) {
    state = s;
    _p.setString(_key, jsonEncode(s.toJson()));
  }

  void setTheme(ThemeMode m) => _save(state.copyWith(themeMode: m));
  void setLocale(String code) => _save(state.copyWith(locale: Locale(code)));
  void finishOnboarding() => _save(state.copyWith(onboarded: true));
  void setPin(String pin) => _save(state.copyWith(pinHash: hashPin(pin)));
  void clearPin() => _save(state.copyWith(clearPin: true));
  void setBiometric(bool v) => _save(state.copyWith(biometric: v));
  void setNotifications(bool v) => _save(state.copyWith(notifications: v));
  void setReminder(int m) => _save(state.copyWith(reminderMinutes: m));
  void setProfile({String? name, String? major, String? faculty, String? number}) =>
      _save(state.copyWith(studentName: name, major: major, faculty: faculty, studentNumber: number));
  void addLog(String entry) => _save(state.copyWith(log: ['${DateTime.now().millisecondsSinceEpoch}|$entry', ...state.log].take(20).toList()));
  bool checkPin(String pin) => state.pinHash == hashPin(pin);
}

/// True once the user unlocked this run (or no PIN is set).
final unlockedProvider = NotifierProvider<UnlockController, bool>(UnlockController.new);

class UnlockController extends Notifier<bool> {
  @override
  bool build() => false;
  void unlock() => state = true;
}
