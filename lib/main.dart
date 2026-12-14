import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/app_state.dart';
import 'data/database.dart';
import 'data/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.open();
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db), prefsProvider.overrideWithValue(prefs)],
    child: const CampusLifeApp(),
  ));
}
