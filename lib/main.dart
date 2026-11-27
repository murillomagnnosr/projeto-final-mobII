import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/repositories/local_workout_repository.dart';
import 'data/storage/key_value_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final repository = LocalWorkoutRepository(SharedPreferencesStorage(prefs));
  runApp(DiarioTreinosApp(repository: repository));
}
