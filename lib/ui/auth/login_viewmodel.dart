import '../../core/base_view_model.dart';
import '../../data/api/api_client.dart';
import '../../data/auth/auth_session.dart';

/// ViewModel da tela de login: campos, validação e envio.
class LoginViewModel extends BaseViewModel {
  LoginViewModel(this._session) : _info = _session.takeSignOutReason();

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static const int minPasswordLength = 6;

  final AuthSession _session;

  String _email = '';
  String _password = '';
  bool _passwordVisible = false;
  bool _submitted = false;
  String? _info;

  String get email => _email;
  String get password => _password;
  bool get passwordVisible => _passwordVisible;

  /// Aviso neutro (ex.: "Sua sessão expirou").
  String? get info => _info;

  String? get emailError {
    if (!_submitted) return null;
    final email = _email.trim();
    if (email.isEmpty) return 'Informe seu e-mail.';
    if (!_emailPattern.hasMatch(email)) return 'E-mail inválido.';
    return null;
  }

  String? get passwordError {
    if (!_submitted) return null;
    if (_password.isEmpty) return 'Informe sua senha.';
    if (_password.length < minPasswordLength) {
      return 'A senha tem pelo menos $minPasswordLength caracteres.';
    }
    return null;
  }

  void setEmail(String value) {
    _email = value;
    _clearMessages();
    notifyListeners();
  }

  void setPassword(String value) {
    _password = value;
    _clearMessages();
    notifyListeners();
  }

  void togglePasswordVisibility() {
    _passwordVisible = !_passwordVisible;
    notifyListeners();
  }

  /// Valida e tenta entrar. Retorna `true` se o login deu certo (a troca de
  /// tela é feita pelo `AuthGate`, que observa a sessão).
  Future<bool> submit() async {
    if (isLoading) return false;
    _submitted = true;
    _info = null;
    if (emailError != null || passwordError != null) {
      notifyListeners();
      return false;
    }
    setError(null);
    setLoading(true);
    try {
      await _session.login(_email.trim(), _password);
      return true;
    } catch (e) {
      setError(describeError(e, 'Não foi possível entrar.'));
      return false;
    } finally {
      setLoading(false);
    }
  }

  void _clearMessages() {
    _info = null;
    if (error != null) setError(null);
  }
}
