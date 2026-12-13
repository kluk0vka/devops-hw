## ДЗ 1. Dokku и GitHub Actions

```bash
git checkout devops-hw1
```

Используется [демоприложение с занятия](https://github.com/yulyaaamih/demo-app-for-dokku).

На виртуальной машине должны быть установлены Dokku, плагин Redis и настроен self-hosted runner с меткой `dokku-hw1`.

Создание приложения и подключение Redis:

```bash
dokku apps:create demo-app-hw1
dokku redis:create demo-app-hw1-redis
dokku redis:link demo-app-hw1-redis demo-app-hw1
dokku domains:disable demo-app-hw1
dokku ports:set demo-app-hw1 http:8081:8000
```

Для деплоя используется SSH-ключ `~/.ssh/dokku_deploy` пользователя runner. Публичный ключ необходимо добавить в Dokku.

Деплой запускается автоматически при push в ветку `devops-hw1`.

Приложение доступно по адресу `http://<vm-ip>:8081`.

## ДЗ 2. OpenTelemetry

```bash
git checkout devops-hw2
docker compose up -d --build
```

Генерация тестовых запросов:

```bash
docker compose exec api python traffic.py
```

| Сервис | Адрес |
|---|---|
| FastAPI | http://localhost:8000 |
| Swagger | http://localhost:8000/docs |
| Grafana | http://localhost:3000 |
| Prometheus | http://localhost:9090 |
| Jaeger | http://localhost:16686 |

При запуске на виртуальной машине вместо `localhost` используется её IP-адрес.

Дашборд и источники данных Grafana подключаются автоматически. Логи доступны в Grafana через Loki.

Остановка:

```bash
docker compose down
```

## ДЗ 3. Kubernetes

```bash
git checkout devops-hw3
```

Для запуска необходимы настроенный кластер k3s минимум из двух узлов, kubectl и Helm.

Развёртывание:

```bash
bash deploy.sh
```

Проверка:

```bash
kubectl get nodes
kubectl get pods -n cats -o wide
kubectl get clusters -n cats
kubectl get backups -n cats
helm list -n cats
```

Приложение доступно по адресу `http://<node-ip>:30080/cats`.

Резервные копии PostgreSQL сохраняются в MinIO ежедневно.

Восстановление из резервной копии после её успешного создания:

```bash
kubectl apply -f restore.yaml -n cats
kubectl get clusters -n cats
```

## ДЗ 4. Gitleaks

```bash
git checkout devops-hw4
```

В pipeline из первого задания добавлена проверка секретов с помощью Gitleaks.

При push в ветку `devops-hw4` последовательно выполняются два этапа:

1. `secrets-check` — проверка истории коммитов.
2. `deploy` — деплой в Dokku при успешной проверке.

Используется тот же self-hosted runner и отдельное приложение `demo-app` с подключённым Redis.

Результаты выполнения доступны в GitHub Actions.

## ДЗ 5. Terraform и Ansible

```bash
git checkout devops-hw5
```

Необходимы Terraform, Multipass, Ansible и Python 3.

Для подключения используется SSH-ключ `~/.ssh/devops_hw5`. Если его нет, необходимо создать:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/devops_hw5
```

Создание виртуальной машины:

```bash
terraform init
terraform plan
terraform apply
```

Установка Nginx и размещение HTML-страницы:

```bash
bash configure.sh
```

IP-адрес виртуальной машины определяется автоматически. После выполнения скрипта в терминале выводится адрес страницы.

Удаление созданной виртуальной машины:

```bash
terraform destroy
```
