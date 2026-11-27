import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'data/repositories/workout_repository.dart';
import 'ui/exercise_list/exercise_list_view.dart';
import 'ui/shared/app_theme.dart';

/// Raiz do app: injeta o repositório e configura tema e idioma.
class DiarioTreinosApp extends StatelessWidget {
  const DiarioTreinosApp({super.key, required this.repository});

  final WorkoutRepository repository;

  @override
  Widget build(BuildContext context) {
    return Provider<WorkoutRepository>.value(
      value: repository,
      child: MaterialApp(
        title: 'Diário de Treinos',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: ExerciseListView.create(),
      ),
    );
  }
}
