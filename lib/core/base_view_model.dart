import 'package:flutter/foundation.dart';

/// Base dos ViewModels: estado de carregamento/erro e notificação segura.
abstract class BaseViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _error;
  bool _disposed = false;

  bool get isLoading => _isLoading;
  String? get error => _error;

  @protected
  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @protected
  void setError(String? message) {
    _error = message;
    notifyListeners();
  }

  /// Ignora notificações depois do `dispose` (ex.: Future que termina após
  /// o usuário sair da tela).
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
