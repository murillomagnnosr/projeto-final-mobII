// Aparência: padrão segue o celular; dá para fixar claro ou escuro no Perfil.
import 'package:diario_treinos/app.dart';
import 'package:diario_treinos/data/settings/theme_storage.dart';
import 'package:diario_treinos/ui/settings/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  group('ThemeController', () {
    test('padrão é seguir o celular', () {
      expect(ThemeController().mode, ThemeMode.system);
    });

    test('troca, avisa a tela e salva a escolha', () async {
      final storage = InMemoryThemeStorage();
      final theme = ThemeController(storage);
      var notified = 0;
      theme.addListener(() => notified++);

      await theme.setMode(ThemeMode.dark);
      await theme.setMode(ThemeMode.dark); // igual: não avisa de novo
      expect(theme.mode, ThemeMode.dark);
      expect(notified, 1);
      expect(storage.read(), ThemeMode.dark);

      // Ao reabrir o app, a escolha volta.
      expect(ThemeController(storage).mode, ThemeMode.dark);
    });

    test('shared_preferences guarda o nome e ignora valor estranho', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPreferencesThemeStorage(prefs);
      expect(storage.read(), isNull);

      await storage.write(ThemeMode.light);
      expect(prefs.getString(SharedPreferencesThemeStorage.key), 'light');
      expect(storage.read(), ThemeMode.light);

      await prefs.setString(SharedPreferencesThemeStorage.key, 'roxo');
      expect(ThemeController(storage).mode, ThemeMode.system);
    });
  });

  testWidgets('Perfil: escolher Escuro, Claro e voltar para Do celular', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    // O "celular" do teste está no modo claro.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    final storage = InMemoryThemeStorage();
    await tester.pumpWidget(
      DiarioTreinosApp(
        session: await newSession(),
        workoutRepository: newRepository(),
        themeController: ThemeController(storage),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();

    Brightness brightness() =>
        Theme.of(tester.element(find.byType(Scaffold).last)).brightness;
    bool selected(ThemeMode mode) => tester
        .widget<ChoiceChip>(find.byKey(ValueKey('theme-${mode.name}')))
        .selected;

    expect(selected(ThemeMode.system), isTrue);
    expect(find.text('Seguindo o celular (agora claro).'), findsOneWidget);
    expect(brightness(), Brightness.light);

    await tester.tap(find.byKey(const ValueKey('theme-dark')));
    await tester.pumpAndSettle();
    expect(selected(ThemeMode.dark), isTrue);
    expect(brightness(), Brightness.dark);
    expect(find.text('Tema escuro fixado neste aparelho.'), findsOneWidget);
    expect(storage.read(), ThemeMode.dark);

    await tester.tap(find.byKey(const ValueKey('theme-light')));
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);

    // De volta ao celular: se o celular ficar escuro, o app acompanha.
    await tester.tap(find.byKey(const ValueKey('theme-system')));
    await tester.pumpAndSettle();
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
    expect(find.text('Seguindo o celular (agora escuro).'), findsOneWidget);
  });
}
