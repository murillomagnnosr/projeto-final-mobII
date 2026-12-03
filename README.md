# Diário de Treinos 🏋️

App Flutter para registrar **exercícios, séries e cargas** e acompanhar a
**evolução de cada exercício em gráfico**. Projeto final de Mobile II, feito
com arquitetura **MVVM** em Dart + Flutter, consumindo uma **API REST servida
por um servidor mock** (`tool/mock_server.dart`).

## Telas

| Início (semana) | Dia: combinação | Dia (escuro) | Registro do dia | Mudar dia (manual) | Distribuição desequilibrada |
|---|---|---|---|---|---|
| ![Semana](docs/screenshots/17-semana.png) | ![Dia](docs/screenshots/18-dia.png) | ![Dia escuro](docs/screenshots/18b-dia-escuro.png) | ![Registro do dia](docs/screenshots/19-registro-dia.png) | ![Mudar dia](docs/screenshots/20-mudar-dia.png) | ![Desequilibrada](docs/screenshots/21-desequilibrada.png) |

| Login | Senha errada | Aba Perfil | Sessão expirada | Outra conta (vazia) |
|---|---|---|---|---|
| ![Login](docs/screenshots/01-login.png) | ![Erro](docs/screenshots/01b-login-erro.png) | ![Perfil](docs/screenshots/13-perfil.png) | ![Expirada](docs/screenshots/09-sessao-expirada.png) | ![Admin](docs/screenshots/08-admin-vazio.png) |

| Evolução (carga máx.) | Evolução (volume) | Servidor fora do ar |
|---|---|---|
| ![Carga](docs/screenshots/03-detalhe-carga.png) | ![Volume](docs/screenshots/04-detalhe-volume.png) | ![Sem servidor](docs/screenshots/06-sem-servidor.png) |

| Aba Recordes | Modo escuro (DS) | Tema escuro escolhido no Perfil | Recordes no escuro | Detalhe: Voltar, Início e Sair | Confirmação do Sair | Voltar na aba Recordes |
|---|---|---|---|---|---|---|
| ![Recordes](docs/screenshots/12-recordes.png) | ![Escuro](docs/screenshots/10-modo-escuro.png) | ![Tema escuro](docs/screenshots/22-tema-escuro.png) | ![Recordes escuro](docs/screenshots/12b-recordes-escuro.png) | ![Navegação](docs/screenshots/14-detalhe-navegacao.png) | ![Sair](docs/screenshots/15-sair-confirmar.png) | ![Voltar](docs/screenshots/16-recordes-voltar.png) |

| Validação no login (`DsTextField`) | Nome duplicado (`DsTextField`) | Série inválida — corrigir treino (`DsTextField`) |
|---|---|---|
| ![Validação](docs/screenshots/01c-login-validacao.png) | ![Duplicado](docs/screenshots/11-novo-exercicio.png) | ![Série](docs/screenshots/05b-registrar-erro.png) |

## Como rodar

1. **Suba o servidor mock** (já vem com a divisão semanal de treino — 38 exercícios de segunda a sexta — e 10 semanas de histórico de exemplo):

   ```bash
   dart run tool/mock_server.dart
   ```

   No Android Studio também há a configuração de execução **"Mock Server"**.
   O servidor escuta em `http://localhost:8090`.

2. **Rode o app** em outro terminal:

   ```bash
   flutter pub get
   flutter run
   ```

   No emulador Android o app acessa o computador por `http://10.0.2.2:8090`
   (padrão). Em Web/Windows usa `http://localhost:8090`. Para outro endereço
   (ex.: celular físico na mesma rede):
   `flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8090`.

   Se o emulador ficar sem rede ("Sem conexão com o servidor" mesmo com o mock no ar), encaminhe
   a porta pelo adb e aponte o app para o localhost:

   ```bash
   adb reverse tcp:8090 tcp:8090
   flutter run --dart-define=API_BASE_URL=http://localhost:8090
   ```

3. Testes e análise:

   ```bash
   flutter test     # 104 testes: modelos, ViewModels, login, widgets, servidor mock e app ↔ servidor
   flutter analyze
   ```

**Contas de teste** (aparecem também na tela de login):

| Usuário | E-mail (também aceito) | Senha | Dados |
|---|---|---|---|
| `murillo` | `murillo@treino.dev` | `123456` | Divisão semanal (38 exercícios, seg–sex) com 10 semanas de histórico |
| `admin` | `admin@treino.dev` | `123456` | conta vazia |

**Divisão semanal** da conta `murillo` (só nomes, grupos e dias; as cargas do histórico são
fictícias, para os gráficos terem dados):

| Dia | Combinação | Exercícios (na ordem do treino) |
|---|---|---|
| Segunda | Peito + Tríceps | Supino reto com barra · Supino inclinado com halteres · Crucifixo na máquina (peck deck) · Crossover na polia · Tríceps testa · Tríceps corda · Tríceps francês com halter |
| Terça | Costas + Bíceps | Puxada frontal aberta · Remada curvada com barra · Remada baixa na polia · Remada unilateral com halter · Pulldown com braços estendidos · Rosca direta com barra · Rosca alternada com halteres · Rosca martelo |
| Quarta | Pernas | Agachamento livre · Leg press 45° · Cadeira extensora · Mesa flexora · Cadeira flexora · Stiff com halteres · Elevação pélvica · Panturrilha em pé · Panturrilha sentada |
| Quinta | Ombros | Desenvolvimento com halteres · Elevação lateral com halteres · Elevação lateral na polia · Crucifixo inverso na máquina · Elevação frontal com halteres · Face pull na polia |
| Sexta | Costas + Abdômen | Puxada frontal com pegada neutra · Remada cavalinho · Remada articulada · Pullover na polia · Abdominal na polia com corda · Elevação de pernas · Prancha abdominal · Abdominal bicicleta |

O contrato da API (rotas, formatos, códigos de erro) está em [docs/api.md](docs/api.md).

## Funcionalidades

- **Login** com usuário (ou e-mail) e senha, validado pelo servidor (token Bearer):
  - validação dos campos, mensagem do servidor para senha errada, mostrar/ocultar senha;
  - a sessão fica salva no aparelho (`shared_preferences`): ao reabrir, o app vai direto para a lista;
  - aba **Perfil** com nome, e-mail, resumo do diário, **Aparência** e **Sair da conta**;
  - se o servidor recusar o token (ex.: foi reiniciado), o app fecha as telas abertas e volta ao
    login com o aviso "Sua sessão expirou";
  - cada conta tem os próprios exercícios e treinos.
- **Início em destaque**: cartão com gradiente do DS ("Olá, Murillo!", total de exercícios e de
  treinos) e o **treino de hoje** (no fim de semana, o de segunda) com o botão **Treinar agora**.
- **Semana de treino (segunda a sexta)** na aba Treinos: cada dia mostra a **combinação** de
  exercícios (ex.: Segunda = Peito + Tríceps), a situação na semana atual (**Feito**, **Hoje**,
  **Pendente**, **Em breve**, **Descanso**), o contador "3/5 feitos", a data do último treino e os
  primeiros exercícios do dia **na ordem do treino** (ordem de cadastro).
- **Tela do dia** com cabeçalho em gradiente (combinação, quantidade, último treino) e os
  exercícios **numerados na ordem do treino**.
- **Distribuição manual e justa**: cada exercício tem um dia (escolhido ao cadastrar/editar ou em
  ⋮ → **Mudar dia**). O cartão "Distribuição da semana" mostra em **barras** quantos exercícios há em cada dia (hoje
  em destaque) e
  é **justa** quando a diferença entre o dia mais cheio e o mais vazio cabe na tolerância de
  **metade da média de exercícios por dia** (mínimo 1). Ex.: a divisão 7/8/9/6/8 tem média 7,6 →
  tolerância 4 → justa; um dia vazio no meio de dias cheios não é. Se não for justa, sugere a
  troca (ex.: "Mova um exercício de Sexta (3) para Quarta (1)"). Ao cadastrar, o dia já vem
  sugerido no mais vazio e cada opção mostra quantos exercícios o dia já tem.
- **Registro por dia da semana** (não mais por exercício/grupo): abra o dia → **Registrar treino**
  → uma tela com todos os exercícios do dia.
  - Data padrão = a data mais recente daquele dia da semana; o calendário só deixa escolher o
    mesmo dia da semana, até hoje.
  - Cada exercício tem a caixa "feito hoje" (desmarcado não é salvo) e vem preenchido com as
    séries do último treino; aceita carga com vírgula (`62,5`) e mostra o volume ao vivo.
  - Ao salvar, cada exercício feito vira um registro com a mesma data — por isso cada exercício
    continua com seu gráfico de evolução.
- Cadastro de exercícios com grupo muscular e dia (criar, editar, mudar de dia, excluir).
- Tela do exercício com:
  - **Gráfico de evolução** (fl_chart) com 4 métricas: carga máxima, 1RM estimado (Epley), volume e repetições — toque no ponto para ver data e valor.
  - Recorde pessoal, número de treinos e evolução percentual do primeiro ao último treino.
  - Histórico com destaque do recorde; arraste para excluir (com "Desfazer"), toque para corrigir.
  - Mostra em que dia da semana o exercício é treinado.
- Navegação por abas (`DsNavigationBar`): **Treinos**, **Recordes** (exercício que mais evoluiu e ranking com recorde e evolução % de cada um) e **Perfil** (conta, resumo do diário, grupo muscular mais treinado e sair). As três abas compartilham o mesmo ViewModel.
- Botões de navegação em todas as telas logadas:
  - **Voltar** (seta à esquerda): nas telas internas fecha a tela; nas abas Recordes e Perfil volta
    para a aba visitada antes (ex.: Treinos → Perfil → Recordes, e Voltar refaz o caminho até Treinos);
  - **Início** (casa): fecha o que estiver aberto e volta para a aba Treinos;
  - **Sair** (porta): pede confirmação e encerra a sessão;
  - o botão ◁ **Voltar do Android** segue a mesma lógica — só fecha o app a partir da aba Treinos.
- Tudo é lido e gravado no servidor; erros da API (sem conexão, nome duplicado, validação)
  aparecem como mensagem na tela, com opção de tentar de novo.
- Visual do **Design System Ponto** e textos em pt-BR.
- **Tema claro/escuro**: por padrão segue o celular (**Do celular**); no Perfil → **Aparência**
  dá para fixar **Claro** ou **Escuro**. A escolha fica salva no aparelho (`shared_preferences`,
  `ThemeController`) e a barra ◁ ○ □ do Android acompanha o tema do app.

## Design system

O visual vem do **[Design System Ponto](https://github.com/murillomagnnosr/projetomobileii)**
(`design_system_ponto` 1.1.0), usado como dependência git no `pubspec.yaml` — o app não copia
nada dele; o `pubspec.lock` fixa o commit usado.

```yaml
design_system_ponto:
  git:
    url: https://github.com/murillomagnnosr/projetomobileii.git
    ref: main
```

| Do DS | Onde aparece no app |
|---|---|
| `DsTheme.light()` / `DsTheme.dark()` | `app.dart` — tema do `MaterialApp` (claro/escuro do celular ou o escolhido no Perfil); só o botão flutuante foi acrescentado, com o acento do DS |
| `context.ds` (papéis semânticos) | todas as cores: `accent`, `highlight`, `success`, `danger`, `textSecondary`... — o gráfico também |
| `DsCard` | cartões de exercício, resumo da lista, estatísticas, gráfico, histórico, data do treino, contas de teste |
| `DsStatusPill` | situação do dia (Feito/Hoje/Pendente…), tendência de carga, totais, séries de cada treino, recorde, volume, data |
| `DsColors` (`tide`, `tideDeep`) | gradiente do cartão de início e do cabeçalho do dia (`HeroBanner`) |
| `DsButtonFactory` | `primary` (Entrar, Salvar treino, Adicionar exercício, Tentar de novo) e `ghost` (Adicionar série, faixa de erro) |
| `DsSpacing`, `DsRadius`, `DsSizes`, `DsTypography` | espaçamentos, cantos, tamanhos de ícone e textos de todas as telas |
| `DsTextField` | usuário/e-mail no login, nome no diálogo de exercício, repetições e carga de cada série (com `fieldKey`, `inputFormatters`, `suffix` "kg" e `onSubmitted`) |
| `DsPasswordField` | senha no login (mostrar/ocultar é do próprio componente) |
| `DsNavigationBar` + `DsNavItem` | barra inferior com as abas Treinos, Recordes e Perfil (`HomeShell`), no mesmo modelo da vitrine `DsSampleScreen` |

Só o campo de observações (várias linhas) continua com o `TextField` do Flutter, estilizado
pelo `inputDecorationTheme` do DS.

## Arquitetura MVVM

```
View (Widgets) ──observa──▶ ViewModel (ChangeNotifier) ──usa──▶ WorkoutRepository (interface)
     ▲                              │                                   │
     └──── notifyListeners() ◀──────┘                      RemoteWorkoutRepository
                                                                        │ ApiClient (package:http)
                                                                        ▼
                                                    Servidor mock (tool/mock_server, dart:io)
                                                    dados em memória + seed de exemplo
```

- **Model** (`lib/data/models`): `Exercise`, `WorkoutSet`, `TrainingLog`, `MuscleGroup`, `ProgressMetric`. Imutáveis, com `toJson`/`fromJson` (o mesmo JSON da API) e os cálculos de domínio (volume, carga máxima, 1RM).
- **Repository** (`lib/data/repositories`): `WorkoutRepository` é o contrato; `RemoteWorkoutRepository` fala com a API pelo `ApiClient` (`lib/data/api`), que converte falhas em `ApiException` com mensagem pronta para o usuário.
- **ViewModel** (`lib/ui/*/..._viewmodel.dart`): estende `BaseViewModel` (`ChangeNotifier` com `isLoading`/`error` e notificação segura após `dispose`). Toda regra de tela fica aqui: validação, filtros, pontos do gráfico, estatísticas e tratamento de erros. Não importa nada de `material.dart`.
- **View** (`lib/ui/*/..._view.dart` + `widgets/`): só desenha o estado e repassa eventos ao ViewModel via `provider` (`context.watch` / `context.read`).
- **Autenticação** (`lib/data/auth`, `lib/ui/auth`): `AuthSession` (ChangeNotifier global) guarda usuário e token, usa o `AuthRepository` (`POST /auth/login`, `/auth/logout`) e o `SessionStorage` (`shared_preferences`). O `ApiClient` lê o token da sessão e chama `session.expire()` ao receber 401. O `AuthGate` observa a sessão e mostra a `LoginView` (com `LoginViewModel`) ou a lista; a lista é criada por usuário, então trocar de conta nunca mostra dados da anterior.
- **Servidor mock** (`tool/mock_server/`): `mock_server.dart` (login/token, dados por usuário, rotas, validação, CORS, latência simulada), `seed.dart` (contas e dados de exemplo) e `cli.dart` (opções `--port`, `--empty`, `PORT`, `LATENCY_*`). Usa só `dart:io`.
- Injeção de dependência: o repositório é fornecido na raiz (`Provider<WorkoutRepository>`) e cada tela cria seu ViewModel uma única vez com `ChangeNotifierProvider`. Nos testes, um `InMemoryWorkoutRepository` (em `test/fakes`) substitui o remoto; gerador de ids e relógio são injetáveis.

```
lib/
├── main.dart                     # ApiClient + AuthSession + RemoteWorkoutRepository
├── app.dart                      # MaterialApp, tema, pt-BR, Providers raiz
├── core/                         # BaseViewModel, formatadores, validadores, tipos, dias da semana
├── data/
│   ├── api/                      # ApiClient (token Bearer), ApiException, ApiConfig (URL base)
│   ├── auth/                     # AuthRepository, AuthSession, SessionStorage
│   ├── models/                   # Exercise, TrainingLog, WorkoutSet, User...
│   └── repositories/             # WorkoutRepository + RemoteWorkoutRepository
└── ui/
    ├── auth/                     # AuthGate, LoginView + LoginViewModel
    ├── home/                     # HomeShell: abas com a DsNavigationBar
    ├── navigation/               # AppNavigation (aba aberta, Início) + botões Voltar/Início/Sair
    ├── records/                  # aba Recordes (ranking de evolução)
    ├── profile/                  # aba Perfil (conta, resumo, sair)
    ├── exercise_list/            # aba Treinos: semana, equilíbrio, ações de exercício
    ├── day_workout/              # tela do dia + registro do treino do dia (DayWorkoutFormViewModel)
    ├── exercise_detail/          # gráfico + histórico (widgets/progress_chart.dart)
    ├── training_log_form/        # corrigir um treino já registrado
    └── shared/                   # tema, diálogos, estado vazio, faixa de erro
tool/
├── mock_server.dart              # ponto de entrada: dart run tool/mock_server.dart
└── mock_server/                  # servidor, seed e opções de linha de comando
test/
├── data/                         # modelos e repositório HTTP contra o servidor real
├── tool/                         # contrato do servidor mock
├── ui/                           # ViewModels
└── widget_test.dart
```

## Pacotes

`design_system_ponto` (visual), `provider` (ligação View ↔ ViewModel), `fl_chart` (gráfico), `http` (cliente da API),
`shared_preferences` (sessão salva),
`intl` (formatação pt-BR), `uuid` (ids) e `flutter_localizations`. O servidor mock não
tem dependências além do SDK do Dart.
