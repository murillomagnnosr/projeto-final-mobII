import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'data/auth/auth_session.dart';
import 'data/repositories/workout_repository.dart';
import 'ui/auth/auth_gate.dart';
import 'ui/shared/app_theme.dart';

/// Raiz do app: injeta sessão e repositório e configura tema e idioma.
class DiarioTreinosApp extends StatefulWidget {
  const DiarioTreinosApp({
    super.key,
    required this.session,
    required this.workoutRepository,
  });

  final AuthSession session;
  final WorkoutRepository workoutRepository;

  @override
  State<DiarioTreinosApp> createState() => _DiarioTreinosAppState();
}

class _DiarioTreinosAppState extends State<DiarioTreinosApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  /// Ao sair (ou expirar a sessão) em qualquer tela, fecha as telas abertas
  /// para o AuthGate mostrar o login.
  void _onSessionChanged() {
    if (!widget.session.isSignedIn) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthSession>.value(value: widget.session),
        Provider<WorkoutRepository>.value(value: widget.workoutRepository),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'Diário de Treinos',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const AuthGate(),
      ),
    );
  }
}
