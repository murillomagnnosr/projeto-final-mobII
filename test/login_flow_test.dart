// Fluxo completo de autenticação na interface: login → lista → sair.
import 'package:design_system_ponto/design_system.dart';
import 'package:diario_treinos/app.dart';
import 'package:diario_treinos/data/api/api_client.dart';
import 'package:diario_treinos/data/auth/auth_session.dart';
import 'package:diario_treinos/data/models/muscle_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  Future<AuthSession> pumpSignedOutApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final repository = newRepository();
    await repository.saveExercise(
      exercise('e1', 'Supino reto', MuscleGroup.peito, DateTime.monday),
    );
    final session = await newSession(signedIn: false);
    await tester.pumpWidget(
      DiarioTreinosApp(session: session, workoutRepository: repository),
    );
    await tester.pumpAndSettle();
    return session;
  }

  Future<void> fillAndSubmit(
    WidgetTester tester,
    String email,
    String password,
  ) async {
    await tester.enterText(find.byKey(const ValueKey('login-user')), email);
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      password,
    );
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
  }

  testWidgets('sem sessão abre no login; validação aparece ao enviar', (
    tester,
  ) async {
    await pumpSignedOutApp(tester);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Contas de teste do servidor mock'), findsOneWidget);

    // O visual vem do Design System Ponto, nos modos claro e escuro.
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme?.extension<DsThemeExtension>(), isNotNull);
    expect(
      app.darkTheme?.extension<DsThemeExtension>()?.colors.background,
      DsColors.dark.background,
    );
    expect(find.byType(DsButtonComponent), findsOneWidget);
    expect(find.byType(DsPasswordField), findsOneWidget); // DsPasswordField usa um DsTextField por dentro: usuário + senha = 2.    expect(find.byType(DsTextField), findsNWidgets(2));    // Mostrar/ocultar senha vem do próprio componente do DS.    TextField senha() => tester.widget<TextField>(      find.byKey(const ValueKey('login-password')),    );    expect(senha().obscureText, isTrue);    await tester.tap(find.byTooltip('Mostrar senha'));    await tester.pump();    expect(senha().obscureText, isFalse);

    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe seu usuário ou e-mail.'), findsOneWidget);
    expect(find.text('Informe sua senha.'), findsOneWidget);
  });

  testWidgets('senha errada mostra o erro e continua no login', (tester) async {
    await pumpSignedOutApp(tester);
    await fillAndSubmit(tester, 'murillo@treino.dev', 'errada');
    expect(find.text('Usuário ou senha incorretos.'), findsOneWidget);
    expect(find.text('Supino reto'), findsNothing);
  });

  testWidgets('entra, vê a lista com saudação e sai pela aba Perfil', (
    tester,
  ) async {
    final session = await pumpSignedOutApp(tester);
    await fillAndSubmit(tester, 'murillo', '123456'); // pelo usuário

    expect(session.isSignedIn, isTrue);
    expect(find.text('Olá, Murillo!'), findsOneWidget);
    expect(find.text('Supino reto'), findsOneWidget);

    // Sair agora fica na aba Perfil (DsNavigationBar).
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('murillo@treino.dev'), findsOneWidget);
    await tester.tap(find.text('Sair da conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
    await tester.pumpAndSettle();

    expect(session.isSignedIn, isFalse);
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('sessão expirada em outra tela volta ao login com aviso', (
    tester,
  ) async {
    final session = await pumpSignedOutApp(tester);
    await fillAndSubmit(tester, 'murillo@treino.dev', '123456');
    await tester.tap(find.text('Supino reto'));
    await tester.pumpAndSettle();
    expect(find.text('Gráfico de evolução'), findsOneWidget);

    session.expire(); // o ApiClient faz isso ao receber 401
    await tester.pumpAndSettle();

    expect(find.text('Gráfico de evolução'), findsNothing);
    expect(find.text(AuthSession.expiredMessage), findsOneWidget);
  });

  testWidgets('erro de rede no login aparece na tela', (tester) async {
    final auth = FakeAuthRepository()
      ..failWith = const ApiException('Sem conexão com o servidor.');
    final session = await newSession(signedIn: false, auth: auth);
    await tester.pumpWidget(
      DiarioTreinosApp(session: session, workoutRepository: newRepository()),
    );
    await tester.pumpAndSettle();
    await fillAndSubmit(tester, 'murillo@treino.dev', '123456');
    expect(find.text('Sem conexão com o servidor.'), findsOneWidget);
  });
}
