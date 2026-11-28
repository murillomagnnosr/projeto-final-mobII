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

Ao subir, o servidor já tem **5 exercícios com 10 semanas de treinos** (`tool/mock_server/seed.dart`).
Reiniciar o servidor volta os dados ao seed.

## Recursos

### Exercise

```json
{ "id": "ex-1", "name": "Supino reto", "muscleGroup": "peito", "createdAt": "2026-09-18T00:00:00.000" }
```

`muscleGroup`: `peito`, `costas`, `pernas`, `ombros`, `biceps`, `triceps`, `abdomen`, `outro`.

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

## Rotas

Os ids são gerados pelo app (UUID) e enviados na URL: `PUT` cria (**201**) ou atualiza (**200**).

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
| POST | `/dev/reset` | volta ao seed (`?empty=true` esvazia) |

Validação (400): nome de 1 a 40 caracteres; grupo muscular da lista acima; 1 a 20 séries;
repetições de 1 a 999; carga de 0 a 1000 kg; observações até 200 caracteres; data ISO-8601.

## Erros

Toda resposta de erro tem o formato:

```json
{ "error": { "code": "duplicate_name", "message": "Já existe um exercício com esse nome." } }
```

Códigos: `validation`, `invalid_json`, `duplicate_name`, `unknown_exercise`, `not_found`,
`method_not_allowed` (405), `internal` (500). O app mostra o `message` direto para o usuário.

CORS liberado (`Access-Control-Allow-Origin: *`) para rodar o app no Chrome.
