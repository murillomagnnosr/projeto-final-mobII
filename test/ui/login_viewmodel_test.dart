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
    expect(vm.emailError, isNull);
    expect(vm.passwordError, isNull);
    expect(vm.info, isNull);
  });

  test('valida e-mail e senha ao enviar, sem chamar o servidor', () async {
    expect(await vm.submit(), isFalse);
    expect(vm.emailError, 'Informe seu e-mail.');
    expect(vm.passwordError, 'Informe sua senha.');

    vm
      ..setEmail('ana@')
      ..setPassword('123');
    expect(await vm.submit(), isFalse);
    expect(vm.emailError, 'E-mail inválido.');
    expect(vm.passwordError, 'A senha tem pelo menos 6 caracteres.');
    expect(session.isSignedIn, isFalse);
  });

  test('credenciais erradas mostram a mensagem do servidor', () async {
    vm
      ..setEmail('ana@treino.dev')
      ..setPassword('errada');
    expect(await vm.submit(), isFalse);
    expect(vm.error, 'E-mail ou senha incorretos.');
    expect(vm.isLoading, isFalse);

    vm.setPassword('errada2'); // editar limpa o erro
    expect(vm.error, isNull);
  });

  test('login certo abre a sessão (e-mail com espaços é aceito)', () async {
    vm
      ..setEmail('  ana@treino.dev ')
      ..setPassword('123456');
    expect(await vm.submit(), isTrue);
    expect(session.isSignedIn, isTrue);
    expect(session.user?.name, 'Ana Souza');
    expect(session.token, 'token-ana');
  });

  test('servidor fora do ar vira mensagem de erro', () async {
    auth.failWith = const ApiException('Sem conexão com o servidor.');
    vm
      ..setEmail('ana@treino.dev')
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

    first.setEmail('a'); // começar a digitar esconde o aviso
    expect(first.info, isNull);
  });

  test('alternar visibilidade da senha', () {
    expect(vm.passwordVisible, isFalse);
    vm.togglePasswordVisibility();
    expect(vm.passwordVisible, isTrue);
  });
}
