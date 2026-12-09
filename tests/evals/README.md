# Регрессия Demo Day

Кандидат для проверки роли Quality & Safety — `lab6-quality-demo-v2`. Точка отсчёта — основной backend проекта на коммите `92faedb`. Развёртывание кандидата и фриз публичной версии подтверждает команда Delivery.

## Воспроизведение на теге

```bash
git checkout --detach lab6-quality-demo-v2
git rev-parse HEAD
python -m pip install -r backend/requirements-dev.txt
python -m pytest tests -v
```

[Результат локального прогона](demo-regression.txt) включает проверки темы, разрешённой модели и отказов, а также штатные тесты backend. Прогон API использует локальный TestClient и имитацию внешних зависимостей.

Workflow [Demo Quality Gates](../../.github/workflows/demo-quality-gates.yml) запускает тот же набор на ветке сдачи, в PR в main и при публикации демо-тега. Статус следует сверять с запуском Demo Quality Gates для lab6-quality-demo-v2 в GitHub Actions. Публичный прод-прогон зависит от развёртывания кандидата и предоставленного URL.

[Блок доверия](../../docs/demo/trust-block.md) · [Проверки безопасности](../../docs/demo/redteam-check.md)
