import 'package:diario_treinos/data/api/api_client.dart';
import 'package:diario_treinos/data/auth/auth_session.dart';
import 'package:diario_treinos/ui/auth/login_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late FakeAuthRepository auth;
  late AuthSession session;
  late LoginViewModel vm;

  setUp(() async {
    auth = FakeAuthRepository();
    session = await newSession(signedIn: false, auth: auth);
    vm = LoginViewModel(session);
  });

  test('não mostra erros antes de tentar entrar', () {
    expect(vm.loginError, isNull);
    expect(vm.passwordError, isNull);
    expect(vm.info, isNull);
  });

  test('valida e-mail e senha ao enviar, sem chamar o servidor', () async {
    expect(await vm.submit(), isFalse);
    expect(vm.loginError, 'Informe seu usuário ou e-mail.');
    expect(vm.passwordError, 'Informe sua senha.');

    vm
      ..setLogin('murillo@')
      ..setPassword('123');
    expect(await vm.submit(), isFalse);
    expect(vm.loginError, 'E-mail inválido.');
    expect(vm.passwordError, 'A senha tem pelo menos 6 caracteres.');
    expect(session.isSignedIn, isFalse);
  });

  test('aceita usuário simples ou e-mail; recusa usuário com espaço', () async {
    vm
      ..setLogin('meu usuario')
      ..setPassword('123456');
    expect(await vm.submit(), isFalse);
    expect(vm.loginError, 'Usuário inválido.');

    vm.setLogin('murillo');
    expect(vm.loginError, isNull);
    expect(await vm.submit(), isTrue);
    expect(session.user?.email, 'murillo@treino.dev');
  });

  test('credenciais erradas mostram a mensagem do servidor', () async {
    vm
      ..setLogin('murillo@treino.dev')
      ..setPassword('errada');
    expect(await vm.submit(), isFalse);
    expect(vm.error, 'Usuário ou senha incorretos.');
    expect(vm.isLoading, isFalse);

    vm.setPassword('errada2'); // editar limpa o erro
    expect(vm.error, isNull);
  });

  test('login certo abre a sessão (e-mail com espaços é aceito)', () async {
    vm
      ..setLogin('  murillo@treino.dev ')
      ..setPassword('123456');
    expect(await vm.submit(), isTrue);
    expect(session.isSignedIn, isTrue);
    expect(session.user?.name, 'Murillo');
    expect(session.token, 'token-murillo');
  });

  test('servidor fora do ar vira mensagem de erro', () async {
    auth.failWith = const ApiException('Sem conexão com o servidor.');
    vm
      ..setLogin('murillo@treino.dev')
      ..setPassword('123456');
    expect(await vm.submit(), isFalse);
    expect(vm.error, 'Sem conexão com o servidor.');
  });

  test('mostra o aviso de sessão expirada uma única vez', () async {
    final expiring = await newSession();
    expiring.expire();
    expect(expiring.isSignedIn, isFalse);

    final first = LoginViewModel(expiring);
    expect(first.info, AuthSession.expiredMessage);
    expect(LoginViewModel(expiring).info, isNull);

    first.setLogin('a'); // começar a digitar esconde o aviso
    expect(first.info, isNull);
  });

  test('alternar visibilidade da senha', () {
    expect(vm.passwordVisible, isFalse);
    vm.togglePasswordVisibility();
    expect(vm.passwordVisible, isTrue);
  });
}
