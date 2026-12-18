# Навантажувальний тест

Потрібен лише Docker. Запуск у PowerShell із кореня репозиторію:

```powershell
$env:BASE_URL = terraform -chdir=terraform output -raw app_url
docker compose run --rm --no-deps k6
```

Без `BASE_URL` тестується локальний сервіс (спершу `docker compose up -d --build`).

Змінні: `VUS` (50), `RAMP_UP` (2m), `STEADY` (5m), `RAMP_DOWN` (2m).
Підсумок виводиться в термінал, повні дані - у `results/summary.json`.

Перед тестом сценарій реєструє по одному користувачу на кожного VU (`loadtest-...@example.com`). Ці користувачі та їхні нотатки залишаються в базі.
