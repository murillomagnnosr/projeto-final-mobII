# Diário de Treinos 🏋️

App Flutter para registrar **exercícios, séries e cargas** e acompanhar a
**evolução de cada exercício em gráfico**. Projeto final de Mobile II, feito
com arquitetura **MVVM** em Dart + Flutter.

## Telas

| Lista de exercícios | Evolução (carga máx.) | Evolução (volume) | Registrar treino |
|---|---|---|---|
| ![Lista](docs/screenshots/02-lista.png) | ![Carga](docs/screenshots/03-detalhe-carga.png) | ![Volume](docs/screenshots/04-detalhe-volume.png) | ![Registrar](docs/screenshots/05-registrar-treino.png) |

## Funcionalidades

- Cadastro de exercícios com grupo muscular (criar, editar, excluir).
- Registro de treinos por exercício: data, várias séries (repetições × carga) e observações.
  - Novo registro já vem preenchido com as séries do último treino.
  - Aceita carga com vírgula (`62,5`), mostra o volume total ao vivo e valida os campos.
- Tela do exercício com:
  - **Gráfico de evolução** (fl_chart) com 4 métricas: carga máxima, 1RM estimado (Epley), volume e repetições — toque no ponto para ver data e valor.
  - Recorde pessoal, número de treinos e evolução percentual do primeiro ao último treino.
  - Histórico com destaque do recorde; arraste para excluir (com "Desfazer"), toque para editar.
- Lista inicial com resumo, filtro por grupo muscular e tendência da carga (↑/↓) em relação ao treino anterior.
- Botão **"Carregar exemplo"** gera 10 semanas de treinos de 5 exercícios para demonstrar os gráficos.
- Dados salvos no aparelho (`shared_preferences`), tema claro/escuro (Material 3) e textos em pt-BR.

## Arquitetura MVVM

```
View (Widgets)  ──observa──▶  ViewModel (ChangeNotifier)  ──usa──▶  Repository (interface)
     ▲                              │                                     │
     └──── notifyListeners() ◀──────┘                        LocalWorkoutRepository
                                                                          │
                                                             KeyValueStorage (SharedPreferences / memória)
```

- **Model** (`lib/data/models`): `Exercise`, `WorkoutSet`, `TrainingLog`, `MuscleGroup`, `ProgressMetric`. Imutáveis, com `toJson`/`fromJson` e os cálculos de domínio (volume, carga máxima, 1RM).
- **Repository** (`lib/data/repositories`): `WorkoutRepository` é o contrato; `LocalWorkoutRepository` persiste JSON num `KeyValueStorage`, que pode ser o `SharedPreferences` (app) ou memória (testes).
- **ViewModel** (`lib/ui/*/..._viewmodel.dart`): estende `BaseViewModel` (`ChangeNotifier` com `isLoading`/`error` e notificação segura após `dispose`). Toda regra de tela fica aqui: validação, filtros, pontos do gráfico, estatísticas. Não importa nada de `material.dart`.
- **View** (`lib/ui/*/..._view.dart` + `widgets/`): só desenha o estado e repassa eventos ao ViewModel via `provider` (`context.watch` / `context.read`).
- Injeção de dependência: o repositório é fornecido na raiz (`Provider<WorkoutRepository>`) e cada tela cria seu ViewModel uma única vez com `ChangeNotifierProvider`. Gerador de ids e relógio são injetáveis para testes determinísticos.

```
lib/
├── main.dart                     # cria SharedPreferences + repositório
├── app.dart                      # MaterialApp, tema, pt-BR, Provider raiz
├── core/                         # BaseViewModel, formatadores, validadores, tipos
├── data/
│   ├── models/
│   ├── repositories/
│   ├── storage/
│   └── sample/                   # dados de exemplo
└── ui/
    ├── exercise_list/            # tela inicial
    ├── exercise_detail/          # gráfico + histórico (widgets/progress_chart.dart)
    ├── training_log_form/        # registrar/editar séries e cargas
    └── shared/                   # tema, diálogos, estado vazio
```

## Como rodar

```bash
flutter pub get
flutter run          # Android, Web ou Windows
flutter test         # 30 testes: modelos, repositório, ViewModels e widgets
flutter analyze
```

## Pacotes

`provider` (ligação View ↔ ViewModel), `fl_chart` (gráfico), `shared_preferences`
(persistência), `intl` (formatação pt-BR), `uuid` (ids) e `flutter_localizations`.
