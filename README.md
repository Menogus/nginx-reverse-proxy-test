# Тестовый стенд DevOps — nginx reverse proxy chain + X-Forwarded-For

## Описание

Стенд демонстрирует:
- Корректную передачу цепочки IP через несколько nginx reverse proxy
- Защиту от подмены заголовка `X-Forwarded-For` со стороны клиента
- Работу приложения за несколькими nginx

---

## Архитектура

### Компоненты

- **nginx1** — edge proxy, точка входа для клиента (port 8081)
- **nginx2** — промежуточный proxy (internal)
- **nginx3** — промежуточный proxy (internal)
- **app** — backend приложение (port 8080)

### Схема сети

```text
client -> nginx1:8081 -> nginx2 -> nginx3 -> app:8080
                        (цепочка /chain)

client -> nginx1:8081 -> app:8080
                        (прямой /direct)
```

---

## Логика работы X-Forwarded-For

### nginx1 (edge proxy)

Первый nginx принимает запрос от пользователя.

```nginx
proxy_set_header X-Forwarded-For $remote_addr;
```

- Удаляет пользовательский `X-Forwarded-For`
- Создаёт новый заголовок только на основе реального IP клиента

### nginx2 и nginx3

Промежуточные proxy дописывают свой IP к цепочке:

```nginx
proxy_set_header X-Forwarded-For "$http_x_forwarded_for, $remote_addr";
```

---

## Запуск

```bash
docker-compose up -d --build
```

---

## Протокол тестирования

### Тест 1: Прямой маршрут (client → nginx1 → app)

```bash
curl http://localhost:8081/direct
```

**Ожидаемый результат:**
```
=== X-Forwarded-For Header ===
IP count in chain: 1
  [1] <client_ip>
```

### Тест 2: Цепочка proxy (client → nginx1 → nginx2 → nginx3 → app)

```bash
curl http://localhost:8081/chain
```

**Ожидаемый результат:**
```
=== X-Forwarded-For Header ===
IP count in chain: 3
  [1] <client_ip>
  [2] <nginx1_ip>
  [3] <nginx2_ip>
```

### Тест 3: Защита от спуфинга

```bash
curl -H "X-Forwarded-For: 8.8.8.8" http://localhost:8081/chain
```

**Ожидаемый результат:** Поддельный IP `8.8.8.8` **НЕ** попадает в приложение.

```
=== X-Forwarded-For Header ===
IP count in chain: 3
  [1] <client_ip>
  [2] <nginx1_ip>
  [3] <nginx2_ip>
```

Первый nginx игнорирует пользовательский заголовок и создаёт новый на основе `$remote_addr`.

---

## Автоматический тест

```bash
chmod +x test.sh
.test.sh
```

---

## Endpoints

| Endpoint | Маршрут | Описание |
|----------|---------|----------|
| `/direct` | nginx1 → app | Прямой маршрут, 1 IP |
| `/chain` | nginx1 → nginx2 → nginx3 → app | Полная цепочка |
| `/` | nginx1 → nginx2 → nginx3 → app | Default route (цепочка) |

---