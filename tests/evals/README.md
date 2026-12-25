# Регрессия на релизном теге

## Quality Gates на релизе lab5-quality-v2

[Lab 5 Release Quality Gates](../../.github/workflows/lab5-release-quality-gates.yml) запускается при публикации тега `lab5-quality-v*`. Job `quality-gates` проверяет штатные тесты backend, контракт JSON всех 50 ответов и p95 локального генератора <45 с. Неуспешная проверка возвращает ненулевой код. JSON с результатами сохраняется как артефакт запуска. Синтетические замеры содержательного качества отражены в [финальном отчёте](../../docs/quality/final-quality-report.md).

```bash
git checkout --detach lab5-quality-v2
python -m pip install -r backend/requirements-dev.txt
python -m pytest tests -v
python -m tests.evals.run_digest_regression --out digest-regression.json --check
```

[Запуски Quality Gates для тега lab5-quality-v2](https://github.com/vstu-sii/nedelnyy-daydzhest-mobilnogo-geyminga-wthe/actions/workflows/lab5-release-quality-gates.yml?query=branch%3Alab5-quality-v2)
## Дайджест на теге lab5-quality-v1

На замороженной версии веб-прототипа прогнаны 50 вызовов локального генератора по 35 кейсам. В первой двадцатке проверены полнота, факты и релевантность, в первой десятке — тон. Результат против каждого порога приведён в [финальном отчёте](../../docs/quality/final-quality-report.md). Генератор не получает статьи, поэтому 0/29 эталонных событий, 0/60 релевантных пунктов и 0 обработанных статей — результаты проверки, свидетельствующие о провале продуктовых порогов.

```bash
git checkout --detach lab5-quality-v1
python -m tests.evals.run_digest_regression --out digest-regression.json
```

[Тестовые случаи](golden-cases.jsonl) · [50 результатов](digest-regression.json)

## AI-компонент на теге lab5-ai-v1

Релиз `lab5-ai-v1`, коммит `919e70f3ddd07702991199d978b3ee0519f1c17c`. Результат локальной проверки 9 декабря 2026 г.

| Проверка | Результат |
|---|---|
| Полный набор offline-тестов релизной версии | 17/17, код 0 |
| Пересчёт сохранённого эксперимента Qwen | 72 ответа, 6 вариантов, код 0 |
| GitHub Actions при push тега | `Lab5 AI checks / offline-evals` — success |
| Полный end-to-end прогон с новой генерацией Qwen | Открыт. Установленная сборка PyTorch 2.10.0+cpu возвращает torch.cuda.is_available() = False. |
| Цели дайджеста | Сверены отдельным прогоном на теге lab5-quality-v1, результаты выше. |

В исходной ветке Popov666 дополнительно прошли 5 тестов из docs/tests. Они используют заглушки для пользовательского сценария и валидации входа.

## Воспроизведение

В чистой копии репозитория:

```bash
git checkout --detach lab5-ai-v1
git rev-parse HEAD
python -m unittest discover -s evals -p "test_*.py" -v
python evals/summarize_results.py
```

Команда полной генерации из чистой копии на CUDA после установки зависимостей тега:

```bash
python -m evals.run_release --tag lab5-ai-v1 --gpu-hour-usd 0
```

Нулевой тариф применим к фактически бесплатной GPU-сессии. Для платной среды указывается её тариф. Генератор записывает `release-results.json`.

[Локальный протокол](regression-run.txt) · [Исходники тестов на теге](https://github.com/vstu-sii/nedelnyy-daydzhest-mobilnogo-geyminga-wthe/tree/lab5-ai-v1/evals) · [Зелёный запуск по тегу](https://github.com/vstu-sii/nedelnyy-daydzhest-mobilnogo-geyminga-wthe/actions/runs/45883225637)
