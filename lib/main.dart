import 'package:flutter/material.dart';

import 'app.dart';
import 'data/api/api_client.dart';
import 'data/api/api_config.dart';
import 'data/repositories/remote_workout_repository.dart';

/// Os dados vêm do servidor mock: rode `dart run tool/mock_server.dart` antes.
void main() {
  final api = ApiClient(baseUrl: ApiConfig.baseUrl);
  runApp(DiarioTreinosApp(repository: RemoteWorkoutRepository(api)));
}
