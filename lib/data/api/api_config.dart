import 'package:flutter/foundation.dart';

/// Endereço da API (servidor mock em `tool/mock_server.dart`).
///
/// Pode ser trocado na execução:
/// `flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8090`
abstract final class ApiConfig {
  static const int defaultPort = 8090;
  static const String _fromEnvironment = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_fromEnvironment.isNotEmpty) return _fromEnvironment;
    // O emulador Android enxerga o computador pelo IP especial 10.0.2.2.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:$defaultPort';
    }
    return 'http://localhost:$defaultPort';
  }
}
