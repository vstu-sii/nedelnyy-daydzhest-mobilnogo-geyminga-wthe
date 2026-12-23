
# Недельный дайджест мобильного гейминга

[![CI](https://github.com/vstu-sii/nedelnyy-daydzhest-mobilnogo-geyminga-wthe/actions/workflows/ci.yml/badge.svg)](https://github.com/vstu-sii/nedelnyy-daydzhest-mobilnogo-geyminga-wthe/actions/workflows/ci.yml)

## Что это

Проект еженедельного дайджеста новостей и событий мобильного гейминга.

## Команда

- попов666
- санек легкий лагер
- илюха не мажик
- чувилини

## Локальный запуск

### Требования

- Git
- Docker Desktop
- Docker Compose

### Запуск базового окружения

1. Клонировать репозиторий.
2. Перейти в директорию проекта.
3. Создать `.env` из `.env.example`.
4. Запустить приложение:

```bash
docker compose -f docker-compose.yml up -d --build
```

Команда сборки может потребовать отключённого BuildKit на нестандартном
окружении Docker 29; сначала проверьте обычный запуск:

```bash
docker compose -f docker-compose.yml config --quiet
docker compose -f docker-compose.yml build
docker compose -f docker-compose.yml up -d
```

Если BuildKit завершает сборку ошибкой вида
`failed to prepare ... parent snapshot ... does not exist`, попробуйте legacy
builder только для диагностики:

```bash
DOCKER_BUILDKIT=0 docker compose -f docker-compose.yml up -d --build
```

Проверка портов и контейнеров:

```bash
docker compose -f docker-compose.yml ps
curl --fail --max-time 10 http://localhost:8080/
docker compose -f docker-compose.yml exec -T db pg_isready \
  -U digest_user -d gaming_digest
```

При первом запуске PostgreSQL автоматически выполняет SQL-скрипты из `database/migrations`, подключённые в `docker-compose.yml`:

- `002_postgresql_schema.sql` — создание таблиц и индексов.
- `003_seed_demo_data.sql` — добавление демонстрационных данных.

Миграция `004_model_usage.sql` в базовый Compose не подключена и необходима
для `/api/generate`, лимитов запросов и бюджета. После запуска или повторной
инициализации БД примените её вручную:

```bash
docker compose -f docker-compose.yml exec -T db \
  psql -U digest_user -d gaming_digest < database/migrations/004_model_usage.sql
docker compose -f docker-compose.yml restart api
```

Проверка таблиц и health:

```bash
docker compose -f docker-compose.yml exec -T db \
  psql -U digest_user -d gaming_digest \
  -c "SELECT to_regclass('public.model_usage');"
docker compose -f docker-compose.yml exec -T api python -c \
  "import urllib.request; print(urllib.request.urlopen('http://localhost:8000/api/health', timeout=5).read().decode())"
```

Ожидаемый JSON health содержит `"database":"connected"`. Если API остаётся
unhealthy и порт не отвечает, сохраните вывод `docker compose logs api db`,
не удаляйте volume и не считайте генерацию рабочей.

Скрипты выполняются только при первоначальной инициализации пустого PostgreSQL volume.

## Dev-среда

Для разработки используется отдельная конфигурация Docker Compose — `docker-compose.dev.yml`.

Особенности Dev-среды:

- `APP_ENV=development`.
- Автоматическая перезагрузка API при изменении кода (`--reload`).
- Исходный код backend подключён как volume.
- Отдельная база данных `dev-postgres-data`.
- Отдельная Docker-сеть.
- Веб-интерфейс доступен на порту `8082`.
- API доступен на порту `8000`.
- PostgreSQL доступен на порту `5433`.

Создать файл `.env.dev`:

```env
WEB_PORT=8082
APP_ENV=development
POSTGRES_DB=gaming_digest
POSTGRES_USER=digest_user
POSTGRES_PASSWORD=local_dev_password
DATABASE_URL=postgresql://digest_user:local_dev_password@db:5432/gaming_digest
DAILY_REQUEST_LIMIT=20
DAILY_TOKEN_LIMIT=10000
DAILY_SPEND_LIMIT_USD=1.00
SPEND_ALERT_THRESHOLD=0.80
DEMO_PRICE_PER_1000_TOKENS=0.002
```

Запуск Dev:

```bash
docker compose -p digest-dev --env-file .env.dev -f docker-compose.yml -f docker-compose.dev.yml up -d --build
```

Проверка:

- Web: http://localhost:8082
- API: http://localhost:8000/api/health
- Документация API: http://localhost:8000/docs

Остановка Dev:

```bash
docker compose -p digest-dev --env-file .env.dev -f docker-compose.yml -f docker-compose.dev.yml down
```

## Staging-среда

Staging использует ту же базовую конфигурацию, что и Production, но отдельные Docker-образы, базу данных, сеть и настройки.

Особенности Staging:

- `APP_ENV=staging`.
- Используются опубликованные Docker-образы с тегом `lab4-test`.
- Отдельная база данных `staging-postgres-data`.
- Отдельная Docker-сеть `digest-staging-network`.
- Веб-интерфейс доступен на порту `8081`.
- API доступен внутри Docker-сети на порту `8000`.
- Worker запускается отдельно от Dev.

Создать файл `.env.staging`:

```env
IMAGE_TAG=lab4-test
STAGING_DB_PASSWORD=your_strong_password
```

Вместо `your_strong_password` необходимо указать надёжный пароль.

Запуск Staging:

```bash
docker compose -p digest-staging --env-file .env.staging -f docker-compose.yml -f docker-compose.staging.yml up -d
```

Проверка:

- Web: http://localhost:8081
- API проверяется внутри контейнера:

```bash
docker exec digest-staging-api python -c "import urllib.request; print(urllib.request.urlopen('http://localhost:8000/api/health').read().decode())"
```

Остановка Staging:

```bash
docker compose -p digest-staging --env-file .env.staging -f docker-compose.yml -f docker-compose.staging.yml down
```

Для сохранения данных PostgreSQL не использовать `down -v`.

## Production-среда

Production использует отдельную конфигурацию `docker-compose.prod.yml`.

Особенности:

- `APP_ENV=production`.
- Используются опубликованные Docker-образы с тегом `latest` по умолчанию.
- Отдельная база данных `prod-postgres-data`.
- Отдельная Docker-сеть `digest-prod-network`.
- Веб-интерфейс использует порт `8080`.
- API доступен внутри Docker-сети на порту `8000`.
- Настройки и пароль базы данных задаются через `.env.production`.

Создать файл `.env.production` на основе параметров Production-конфигурации. Файл должен содержать необходимые переменные окружения, включая `PROD_DB_PASSWORD`.

Запуск Production:

```bash
docker compose -p digest-prod --env-file .env.production -f docker-compose.yml -f docker-compose.prod.yml up -d
```

Остановка Production:

```bash
docker compose -p digest-prod --env-file .env.production -f docker-compose.yml -f docker-compose.prod.yml down
```

Production-запуск и автоматическое развёртывание на сервере требуют настроенного Production-сервера.

## Различия окружений

| Параметр | Dev | Staging | Production |
|---|---|---|---|
| APP_ENV | development | staging | production |
| Образы | Локальная сборка | lab4-test | latest |
| Web-порт | 8082 | 8081 | 8080 |
| API | localhost:8000 | Внутри Docker | Внутри Docker |
| PostgreSQL | localhost:5433 | Внутри Docker | Внутри Docker |
| Volume БД | dev-postgres-data | staging-postgres-data | prod-postgres-data |
| Назначение | Разработка | Тестирование | Рабочее окружение |

## Ручное применение миграций

Если база данных уже создана и миграции ещё не применялись:

```bash
make migrate
```

Команда предназначена для первоначального применения миграций. Повторный запуск может привести к ошибкам из-за существующих таблиц.

## Проверка приложения

Для проверки генерации дайджеста отправить POST-запрос на `/api/generate` с JSON-полем `topic`.

Результаты генерации сохраняются в таблице `model_results`.

Пример проверки API внутри Compose после применения миграции
`004_model_usage.sql`:

```bash
docker compose -f docker-compose.yml exec -T api python - <<'PY'
import json
import urllib.request

for path, method, body in (
    ("http://127.0.0.1:8000/api/health", "GET", None),
    (
        "http://127.0.0.1:8000/api/generate",
        "POST",
        json.dumps({"topic": "мобильный гейминг"}).encode(),
    ),
):
    headers = {"Content-Type": "application/json"} if body else {}
    request = urllib.request.Request(
        path,
        data=body,
        method=method,
        headers=headers,
    )
    with urllib.request.urlopen(request, timeout=20) as response:
        print(response.status, response.read().decode())
PY
```

В текущей конфигурации базового веб-сервиса `nginx/default.conf` проксирует
`/api/` на внешний Render endpoint вместо локального контейнера `api`. Поэтому
для действительно локальной проверки адреса health/generate используйте API
контейнер внутри Docker-сети или проверьте и исправьте nginx-прокси отдельно от
этой документации. Не используйте команду с production endpoint для проверки
локальной БД и не отправляйте в неё тестовые production-записи.

## Остановка базового окружения

```bash
docker compose -f docker-compose.yml down
```

Для сохранения данных PostgreSQL не использовать `down -v`.

## Безопасность

- Файлы `.env`, `.env.dev`, `.env.staging` и `.env.production` не должны попадать в Git.
- Не хранить пароли и тококи непосредственно в исходном коде.
- Для каждого окружения использовать отдельные настройки и надёжные пароли.
