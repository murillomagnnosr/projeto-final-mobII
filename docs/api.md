# API do Diário de Treinos (servidor mock)

Servidor em `tool/mock_server.dart` (só `dart:io`, dados em memória).

```bash
dart run tool/mock_server.dart            # http://localhost:8090, com dados de exemplo
dart run tool/mock_server.dart --empty    # começa vazio
dart run tool/mock_server.dart --port 9000
```

| Variável de ambiente | Padrão | Uso |
|---|---|---|
| `PORT` | `8090` | porta (o `--port` tem prioridade; `0` escolhe uma livre) |
| `LATENCY_MIN_MS` / `LATENCY_MAX_MS` | `150` / `400` | latência simulada por requisição |

No emulador Android o computador é `http://10.0.2.2:8090` (já é o padrão do app).
Para outro endereço: `flutter run --dart-define=API_BASE_URL=http://IP:PORTA`.

## Contas e autenticação

| Usuário | E-mail | Senha | Dados iniciais |
|---|---|---|---|
| `murillo` | `murillo@treino.dev` | `123456` | Divisão semanal: 38 exercícios de segunda a sexta, com 10 semanas de histórico (`tool/mock_server/seed.dart`) |
| `admin` | `admin@treino.dev` | `123456` | vazia |

Cada usuário só enxerga e altera os próprios exercícios e treinos. As rotas de dados exigem o
cabeçalho `Authorization: Bearer <token>`, com o token devolvido pelo login; sem ele (ou com token
inválido) a resposta é **401** `unauthorized`, e o app volta para a tela de login.

Os tokens ficam só na memória do servidor: **reiniciar o servidor invalida todas as sessões** e volta
os dados ao seed.

| Método | Rota | Corpo | Resposta |
|---|---|---|---|
| POST | `/auth/login` | `{"login", "password"}` — `login` é o usuário ou o e-mail (a chave `email` também é aceita) | `{"token", "user": {"id","username","name","email"}}` · 400 campos vazios · 401 `invalid_credentials` |
| GET | `/auth/me` | — | usuário do token · 401 |
| POST | `/auth/logout` | — | 204 (token deixa de valer) · 401 |

## Recursos

### Exercise

```json
{ "id": "ex-1", "name": "Supino reto", "muscleGroup": "peito", "weekday": 1, "createdAt": "2026-09-18T00:00:00.000" }
```

`muscleGroup`: `peito`, `costas`, `pernas`, `ombros`, `biceps`, `triceps`, `abdomen`, `outro`.

`weekday` (opcional): dia de treino do exercício, `1` (segunda) a `5` (sexta), ou `null` quando ainda
não foi distribuído. Outros valores voltam **400** `validation`. Os treinos de um dia são
registrados como um `TrainingLog` por exercício, todos com a mesma `date`.

### TrainingLog

```json
{
  "id": "log-1-10",
  "exerciseId": "ex-1",
  "date": "2026-11-27T00:00:00.000",
  "sets": [{ "reps": 10, "weightKg": 60.0 }, { "reps": 8, "weightKg": 62.5 }],
  "notes": ""
}
```

## Rotas de dados (com token)

Os ids são gerados pelo app (UUID) e enviados na URL: `PUT` cria (**201**) ou atualiza (**200**).
`/health` e `/dev/reset` não exigem token.

| Método | Rota | Resposta |
|---|---|---|
| GET | `/health` | `{"status":"ok"}` |
| GET | `/exercises` | lista ordenada por nome |
| GET | `/exercises/{id}` | exercício · 404 |
| PUT | `/exercises/{id}` | 201/200 · 400 validação · 409 nome duplicado |
| DELETE | `/exercises/{id}` | 204 (apaga também os treinos) · 404 |
| GET | `/logs?exerciseId={id}` | treinos ordenados por data (sem filtro: todos) |
| PUT | `/logs/{id}` | 201/200 · 400 validação · 422 exercício inexistente |
| DELETE | `/logs/{id}` | 204 · 404 |
| POST | `/dev/reset` | volta ao seed (`?empty=true` esvazia); mantém os tokens |

Validação (400): nome de 1 a 40 caracteres; grupo muscular da lista acima; `weekday` 1–5 ou null; 1 a 20 séries;
repetições de 1 a 999; carga de 0 a 1000 kg; observações até 200 caracteres; data ISO-8601.

## Erros

Toda resposta de erro tem o formato:

```json
{ "error": { "code": "duplicate_name", "message": "Já existe um exercício com esse nome." } }
```

Códigos: `validation`, `invalid_json`, `invalid_credentials` (401), `unauthorized` (401),
`duplicate_name`, `unknown_exercise`, `not_found`, `method_not_allowed` (405), `internal` (500).
O app mostra o `message` direto para o usuário.

CORS liberado (`Access-Control-Allow-Origin: *`, cabeçalhos `Content-Type` e `Authorization`) para
rodar o app no Chrome.
