import 'package:design_system_ponto/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'data/auth/auth_session.dart';
import 'data/repositories/workout_repository.dart';
import 'ui/auth/auth_gate.dart';
import 'ui/navigation/app_navigation.dart';

/// Raiz do app: injeta sessão e repositório e configura tema e idioma.
/// O visual vem do Design System Ponto (`DsTheme`), dependência git do
/// repositório murillomagnnosr/projetomobileii.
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
  late final AppNavigation _navigation = AppNavigation(_navigatorKey);

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    _navigation.dispose();
    super.dispose();
  }

  /// Ao sair (ou expirar a sessão) em qualquer tela, fecha as telas abertas
  /// e volta à primeira aba, para o AuthGate mostrar o login.
  void _onSessionChanged() {
    if (!widget.session.isSignedIn) _navigation.reset();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthSession>.value(value: widget.session),
        ChangeNotifierProvider<AppNavigation>.value(value: _navigation),
        Provider<WorkoutRepository>.value(value: widget.workoutRepository),
      ],
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'Diário de Treinos',
        debugShowCheckedModeBanner: false,
        theme: _withAppExtras(DsTheme.light(), DsColors.light),
        darkTheme: _withAppExtras(DsTheme.dark(), DsColors.dark),
        themeMode: ThemeMode.system,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const AuthGate(),
      ),
    );
  }
}

/// O DS Ponto não define o botão flutuante; aqui ele ganha o acento e o
/// formato de pílula do DS, sem alterar nada do tema original.
ThemeData _withAppExtras(ThemeData base, DsSemanticColors c) => base.copyWith(
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: c.accent,
    foregroundColor: c.textOnAccent,
    elevation: 2,
    shape: const StadiumBorder(),
    extendedTextStyle: DsTypography.label,
  ),
);
