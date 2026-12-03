import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/api/api_client.dart';
import 'data/api/api_config.dart';
import 'data/auth/auth_repository.dart';
import 'data/auth/auth_session.dart';
import 'data/auth/session_storage.dart';
import 'data/repositories/remote_workout_repository.dart';
import 'data/settings/theme_storage.dart';
import 'ui/settings/theme_controller.dart';

/// Os dados vêm do servidor mock: rode `dart run tool/mock_server.dart` antes.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  // O ApiClient lê o token da sessão e avisa a sessão quando ele expira (401).
  late final AuthSession session;
  final api = ApiClient(
    baseUrl: ApiConfig.baseUrl,
    tokenProvider: () => session.token,
    onUnauthorized: () => session.expire(),
  );
  session = AuthSession(
    RemoteAuthRepository(api),
    SharedPreferencesSessionStorage(prefs),
  );
  await session.restore();

  runApp(
    DiarioTreinosApp(
      session: session,
      workoutRepository: RemoteWorkoutRepository(api),
      // Padrão: tema do celular; a escolha do Perfil fica salva no aparelho.
      themeController: ThemeController(SharedPreferencesThemeStorage(prefs)),
    ),
  );
}
