# Infobase Update Service (IBUS)

Сервис управления автообновлением информационных баз 1С.

ver. 1.0.5.1

## Методы API

[POST /api/v1/tasks - Получить задание на обновление информационной базы 1С](#post-task)

[POST /api/v1/tasks/{task-id}/state - Записать изменение состояния задания](#post-task-state)

[POST /api/v1/tasks/{task-id}/heartbeat - Сообщить о продолжении работы по заданию обновления (задание не упало и не зависло)](#post-heartbeat)

[GET /api/v1/clients/{sid}/subscriptions/list - Получить состояние всех подписок клиента](#get-subscriptions)

[GET /api/v1/subscriptions/{subscription-id}/update-history-full - Получить полную историю обновления ИБ](#get-update-history-full)

[GET /api/v1/subscriptions/{subscription-id}/update-history - Получить краткую историю обновления ИБ](#get-update-history)

[PUT /api/v1/subscriptions - Подписать ИБ на обновления / активировать существующую подписку](#put-subscription)

<!-- [PATCH /api/v1/subscriptions/{ib-name} - Отписать ИБ от обновлений (деактивировать подписку)](#put-subscription-inactive) -->

[PATCH /api/v1/subscriptions/{site-id} - Отписать ИБ от обновления (деактивировать подписку)](#unsubscribe)

[DELETE /api/v1/subscriptions/{site-id} - Удалить подписку (служебный метод)](#delete-subscription)

[PATCH /api/v1/infobases/{ib-name}/ - Изменить свойства информационной базы](#patch-infobase)

---

## <a id="post-task">POST /api/v1/tasks - Получить задание на обновление информационной базы 1С</a>

#### Описание:

В момент вызова этого метода сервис выбирает наиболее приоритетную информационную базу и регистрирует задание на ее обновление.

**URL на тестовой площадке:** `http://192.168.62.6/ibus-test/hs/api/v1/tasks`

**Параметры url:**

Нет.

**Заголовки:**

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

**Тело запроса:**

```json
{
    "params": {
        "agent_host": "hostname"
    }
}
```

**Описание полей тела запроса:**

- `agent_host` – агент-хост; сервер, на котором размещен автоматизатор обновления.

**Пример запроса:**

```
POST http://192.168.62.6/ibus-test/hs/api/v1/tasks
X-Token: KRuJkXYjcpWsSO+x4KTNyGDlRR9/xuu4TWjadjQtse4=
```

```json
{
    "params": {
        "agent_host": "host-152"
    }
}
```

**Пример ответа:**

```json
{
   "code": 4301,
   "details": "Создано",
   "result":    {
      "task_id": 2833642,
      "target_version": "3.0.168.25",
      "subscription_id": 76030,
      "configuration_id": 2,
      "configuration_name": "Бухгалтерия предприятия, редакция 3.0",
      "infobase_id": 60508,
      "infobase_name": "sc0811256_a138fc1d-7169-40d8-bd99-4051827b5daa",
      "application_server": "app-srv1c-11-ha.foss.scloud.local:1541",
      "database_server": "sql-pg-ns16-9.foss.scloud.local"
   }
}
```

**Описание полей ответа:**

- `task_id` – идентификатор задания.
- `target_version` – целевая версия; на эту версию нужно обновить ИБ.
- `subscription_id` – идентификатор подписки.
- `configuration_id` – идентификатор конфигурации 1С в сервисе IBUS.
- `configuration_name` – полное имя конфигурации 1С.
- `infobase_id` – идентификатор ИБ клиента в сервисе IBUS.
- `infobase_name` – имя информационной базы.
- `application_server` – имя сервера приложений (сервера 1С) информационной базы.
- `database_server` – имя сервера СУБД информационной базы.

**Коды ответа:**

- `4301 [HTTP 200]` - Создано.
- `4304 [HTTP 200]` - Не найдено (допустимый результат).
- `3140 [HTTP 200]` - Все сервера облака переведены администратором в режим, запрещающий автообновление ИБ клиентов.
- `3141 [HTTP 200]` - Использование хоста агента заблокировано администратором.
- `3142 [HTTP 200]` - Превышено максимальное количество потоков обновления ИБ на хост агента автообновления.
- `2205 [HTTP 403]` - Токен не валиден.
- `2201 [HTTP 400]` - Параметры запроса не валидны.
- `2144 [HTTP 500]` - Попытка создать дублирующее задание обновления ИБ (может возникать при большом числе одновременных обращений агентов за новым заданием; клиенту, получившему такую ошибку, нужно повторить запрос).
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера (самая общая ошибка, возвращается во всех прочих случаях).

## <a id="post-task-state">POST /api/v1/tasks/{task-id}/state - Записать изменение состояния задания</a>

#### Описание:

Позволяет передать в сервис данные о ходе работ по заданию обновления ИБ.

История состояний имеет иерархию с 3 уровнями:
- **Задание** – все задание в целом. Например, обновление конфигурации с 1.0.0.0 на 1.5.43.18. Может содержать в себе множество этапов.
- **Этап обновления** – обновление информационной базы на одну конкретную версию. Например, обновление с 1.0.0.0 на 1.1.3.5 – первый этап задания, а с 1.1.3.5 на 1.3.0.15 – второй.
- **Шаги обновления** – части, на которые делится один этап обновления.

Всего существует 10 видов событий, которые разделяются на 4 категории:
- **События задания обновления**
  - `TaskStart` – Старт работы по заданию
  - `TaskFinish` – Завершения работ по заданию
- **События этапов обновления**
  - `StageStart` - Старт этапа обновления
  - `StageFinish` – Завершения этапа обновления
- **Шаги обновления**
  - `InfobaseSessionsStartBanOn` - Блокировка базы
  - `InfobaseBackup` - Выполнение резервного копирования
  - `ConfigFileApplication` - Установка cf
  - `ThinClientStartSSLHandlersActivation` - Открытие базы и применение обновления
  - `InfobaseSessionsStartBanOff` - Разблокировка базы
- **Ошибки**
  - `Error` – Ошибка

При передаче событий `Error` с кодом 101 задание удаляется из списка активных, но счетчик ошибок по ИБ не увеличивается, т.к. это ошибка сервиса, а не проблема ИБ. Также выполняется обновление информации о версии ИБ.

При передаче событий `Error` с кодами 202, 300, 301, 304, 305, 306 происходит стандартная обработка ошибки (запись в историю, отмена задания, увеличение счетчика ошибок обновления ИБ) плюс удаляется подписка на обновления для этой ИБ, т.к. пытаться повторно обновить такую ИБ нет смысла.

**URL на тестовой площадке:** `http://192.168.62.6/ibus-test/hs/api/v1/tasks/{task-id}/state`

**Параметры url:**

- `task-id` – идентификатор задания обновления ИБ

**Заголовки:**

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

**Тело запроса:**

```json
{
    "params": {
        "event_type": "",
        "event_timestamp": "",
        "description": "",
        "current_version": "",
        "target_version": "",
        "number_of_stages_planned": 0,
        "stage_id": 0,
        "step_id": 0,
        "error_description": "",
        "error_code": 0
    }
}
```

**Описание полей тела запроса:**

- `event_type` – тип события
- `event_timestamp` – момент события; timestamp ISO8601 в формате YYYY-MM-DDTHH:mm:ss.xxxxxx; поддерживается 3 варианта: без дробных долей секунды, с миллисекундами и с микросекундами.
- `description` – описание события
- `current_version` – текущая версия конфигурации в формате 1.12.3.154. В зависимости от вида события и прогресса обновления будет принимать разные значения.
- `target_version` - целевая версия конфигурации в формате 1.12.3.154. В зависимости от вида события и прогресса обновления будет принимать разные значения.
- `number_of_stages_planned` – запланированное число этапов обновления; имеет смысл только для событий задания.
- `stage_id` – идентификатор этапа обновления; uuid; генерируется клиентом.
- `step_id` - идентификатор шага обновления; uuid; генерируется клиентом.
- `error_description` – описание ошибки.
- `error_code` – код ошибки агента обновления "Автоматизатора".

**Коды завершения обновления "Автоматизатора":**

| **Успех** | **Предупреждение** | **Ошибка** |
| --- | --- | --- |
| Обновление завершено<br>Код 100 | Готова к обновлению<br>Код 200 | Конфигурация отсутствует (пустая база)<br>Код 300 |
| Актуальная версия<br>Код 101 | Отменено пользователем<br>Код 201 | Отказано в доступе<br>Код 301 |
| | Требуется пароль<br>Код 202 | Недостаточно места на диске<br>Код 302 |
| | Неизвестная конфигурация (анализ не выполнялся)<br>Код 203 | Не удалось заблокировать базу данных<br>Код 303 |
| | | Нарушена целостность конфигурации<br>Код 304 |
| | | Конфигурация снята с поддержки<br>Код 305 |
| | | Не удается найти указанный путь к базе<br>Код 306 |
| | | Не удалось определить конфигурацию базы данных<br>Код 307 |
| | | Не классифицированная ошибка обновления<br>Код 399 |
| | | Задание признано завершившимся с ошибкой на основании превышения лимита пропусков heartbeat. Код фиктивный в том смысле, что является не кодом завершения Автоматизатора обновлений, а кодом самого IBUS.<br>Код 900 |

**Пример запроса:**

```http
POST http://192.168.62.6/ibus-test/hs/api/v1/tasks/157/state
X-Token: KRuJkXYjcpWsSO+x4KTNyGDlRR9/xuu4TWjadjQtse4=
```
**Event Types: TaskStart and TaskFinish**

```json
{
    "params": {
        "event_type": "TaskStart",
        "event_timestamp": "2023-05-16T15:20:20.123461",
        "description": "Запущено задание обновления с 1.0.0.0 на 1.5.43.18",
        "current_version": "1.0.0.0",
        "target_version": "1.5.43.18",
        "number_of_stages_planned": 3,
        "stage_id": null,
        "step_id": null,
        "error_description": null,
        "error_code": null
    }
}
```

**Event Types: StageStart and StageFinish**

```json
{
    "params": {
        "event_type": "StageStart",
        "event_timestamp": "2023-05-16T15:22:20.000001",
        "description": "Запущено обновление на версию 1.1.3.5",
        "current_version": "1.0.0.0",
        "target_version": "1.1.3.5",
        "number_of_stages_planned": null,
        "stage_id": "a08cb5a4-c8e1-4f8b-84ca-c4c4b978c0f9",
        "step_id": null,
        "error_description": null,
        "error_code": null
    }
}
```

**Event Types: InfobaseSessionsStartBanOn, InfobaseBackup, ConfigFileApplication, ThinClientStartSSLHandlersActivation, InfobaseSessionsStartBanOff**

```json
{
    "params": {
        "event_type": "InfobaseBackup",
        "event_timestamp": "2023-05-16T15:25:20.000001",
        "description": "Выполнен шаг 'Резервное копирование ИБ'",
        "current_version": null,
        "target_version": null,
        "number_of_stages_planned": null,
        "stage_id": "a08cb5a4-c8e1-4f8b-84ca-c4c4b978c0f9",
        "step_id": "15d9c7d9-1120-44c2-b87b-0c59265e9a82",
        "error_description": null,
        "error_code": null
    }
}
```

**Event Type: Error**

```json
{
    "params": {
        "event_type": "Error",
        "event_timestamp": "2023-05-16T15:41:11.987654",
        "description": "Ошибка",
        "current_version": null,
        "target_version": null,
        "number_of_stages_planned": null,
        "stage_id": "a08cb5a4-c8e1-4f8b-84ca-c4c4b978c0f9", // заполняется, если известен этап, на котором произошла ошибка
        "step_id": "15d9c7d9-1120-44c2-b87b-0c59265e9a82", // заполняется, если известен шаг, на котором произошла ошибка
        "error_description": "Ошибка установки блокировки ИБ",
        "error_code": 303
    }
}
```

**Пример ответа:**

```json
{
   "code": 4300,
   "details": "Выполнено успешно",
   "result": null
}
```

**Коды ответа:**

- `4300 [HTTP 200]` – Выполнено успешно
- `2205 [HTTP 403]` - Токен не валиден
- `2204 [HTTP 404]` - Не найдено (ошибка)
- `2201 [HTTP 400]` - Параметры запроса не валидны
- `2200 [HTTP 400]` - Некорректный запрос
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера. Самая общая ошибка, возвращается во всех прочих случаях.

## <a id="post-heartbeat">POST /api/v1/tasks/{task-id}/heartbeat - Сообщить о продолжении работы по заданию обновления (задание не упало и не зависло)</a>

#### Описание:

Сообщает сервису о том, что работы по заданию обновления успешно продолжаются. Нужно для отслеживания зависаний и 
падений. Если клиент перестанет передавать heartbeat, то спустя некоторое время задание обновления будет признано 
завершившимся с ошибкой и удалено из активных.

**URL на тестовой площадке:** `http://192.168.62.6/ibus-test/hs/api/v1/tasks/{task-id}/heartbeat`

**Параметры url:**

- `task-id` – идентификатор задания обновления ИБ

**Заголовки:**

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

**Тело запроса:**

```json
{
    "params": {
        "event_timestamp": "2023-05-16T15:20:20.123456"
    }
}
```

**Описание полей тела запроса:**

- `event_timestamp` – момент события; timestamp ISO8601 в формате YYYY-MM-DDTHH:mm:ss.xxxxxx; поддерживается 3 варианта: без дробных долей секунды, с миллисекундами и с микросекундами.

**Пример запроса:**

```http
POST http://192.168.62.6/ibus-test/hs/api/v1/tasks/157/heartbeat
X-Token: KRuJkXYjcpWsSO+x4KTNyGDlRR9/xuu4TWjadjQtse4=

{
    "params": {
        "event_timestamp": "2023-05-16T15:20:20.123456"
    }
}
```

**Пример ответа:**

```json
{
    "code": 4301,
    "details": "Создано",
    "result": null
}
```

**Коды ответа:**

- `4301 [HTTP 200]` - Создано
- `2205 [HTTP 403]` - Токен не валиден
- `2201 [HTTP 400]` - Параметры запроса не валидны
- `2204 [HTTP 404]` - Не найдено (ошибка)
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера. Самая общая ошибка, возвращается во всех прочих случаях.

---

## <a id="get-subscriptions">GET /api/v1/clients/{sid}/subscriptions/list - Получить состояние всех подписок клиента</a>

#### Описание:

Возвращает имена информационных баз и активность подписки по всем подпискам клиента.

**URL на тестовой площадке:** `http://192.168.62.6/ibus-test/hs/api/v1/clients/{sid}/subscriptions/list`

**Параметры url:**

- `sid` – идентификатор клиента в AD / FreeIPA

**Заголовки:**

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

**Пример запроса:**

```http
GET http://192.168.62.6/ibus-test/hs/api/v1/clients/S-345-1746378641237846-7234672364726-2374672364/subscriptions/list
X-Token: KRuJkXYjcpWsSO+x4KTNyGDlRR9/xuu4TWjadjQtse4=
```

**Пример ответа:**

```json
{
  "code": 4300,
  "details": "Выполнено успешно",
  "result": [
      {
        "infobase_name": "sc345_buh3_corp",
        "is_active": true
      },
      {
        "infobase_name": "sc345_buh3_black",
        "is_active": true
      },
      {
        "infobase_name": "sc345_trade_efremov",
        "is_active": true
      },
      {
        "infobase_name": "sc345_trade_kimovsk",
        "is_active": true
      },
      {
        "infobase_name": "sc345_trade_plavsk",
        "is_active": true
      },
      {
        "infobase_name": "sc345_trade_tula",
        "is_active": true
      },
      {
        "infobase_name": "sc345_buh3",
        "is_active": true
      },
      {
        "infobase_name": "sc345_buh_archive",
        "is_active": true
      }
  ]
}
```

**Описание полей ответа:**

- `infobase_name` – имя информационной базы
- `is_active` – признак активности подписки

**Коды ответа:**

- `4300 [HTTP 200]` – Выполнено успешно
- `4304 [HTTP 200]` - Не найдено (допустимый результат). Возвращается при отсутствии подписок у клиента или самого клиента.
- `2205 [HTTP 403]` - Токен не валиден
- `2201 [HTTP 400]` - Параметры запроса не валидны
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера. Самая общая ошибка, возвращается во всех прочих случаях.

## <a id="get-update-history-full">GET /api/v1/subscriptions/{subscription-id}/update-history-full - Получить полную историю обновления ИБ</a>

#### Описание:

Возвращает историю обновления ИБ со всеми подробностями. Планируется к использованию сотрудниками техподдержки.

**URL на тестовой площадке:** `http://192.168.62.6/ibus-test/hs/api/v1/subscriptions/{subscription-id}/update-history-full`

**Параметры url:**

- `subscription-id` – идентификатор подписки в БД сайта; это временное решение.

**Заголовки:**

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

**Пример запроса:**

```http
GET http://192.168.62.6/ibus-test/hs/api/v1/subscriptions/1000000389/update-history-full
X-Token: KRuJkXYjcpWsSO+x4KTNyGDlRR9/xuu4TWjadjQtse4=
```

**Пример ответа:**

```json
{
  "code": 4300,
  "details": "Выполнено успешно",
  "result": [
    {
      "timestamp": "2023-06-07T22:27:49.274139",
      "task": 409,
      "event_type": "TaskStart",
      "description": "Запущено задание обновления с 1.0.0.0 на 1.5.43.18",
      "current_version": "1.0.0.0",
      "target_version": "1.5.43.18",
      "stages_planned": 3,
      "stage": null,
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:27:53.434684",
      "task": 409,
      "event_type": "StageStart",
      "description": "Запущенообновлениенаверсию 1.1.3.5",
      "current_version": "1.0.0.0",
      "target_version": "1.1.3.5",
      "stages_planned": null,
      "stage": "a08cb5a4-c8e1-4f8b-84ca-c4c4b978c0f9",
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:27:58.553022",
      "task": 409,
      "event_type": "InfobaseSessionsStartBanOn",
      "description": "Выполненшаг\"БлокировкаИБ\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "a08cb5a4-c8e1-4f8b-84ca-c4c4b978c0f9",
      "step": "f1f740ad-ee7f-4a55-96b3-3ec6d2321b0e",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:02.843124",
      "task": 409,
      "event_type": "InfobaseBackup",
      "description": "Выполненшаг\"РезервноекопированиеИБ\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "a08cb5a4-c8e1-4f8b-84ca-c4c4b978c0f9",
      "step": "15d9c7d9-1120-44c2-b87b-0c59265e9a82",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:06.206191",
      "task": 409,
      "event_type": "ConfigFileApplication",
      "description": "Выполненшаг\"Применение .cf\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "a08cb5a4-c8e1-4f8b-84ca-c4c4b978c0f9",
      "step": "285302d5-c4a1-4aa2-a87f-325a1abb3392",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:10.633657",
      "task": 409,
      "event_type": "ThinClientStartSSLHandlersActivation",
      "description": "Выполнен шаг \"Применение обработчиков БСП\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "a08cb5a4-c8e1-4f8b-84ca-c4c4b978c0f9",
      "step": "31b064ea-ebe9-4c06-875a-b9a298047fee",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:13.742606",
      "task": 409,
      "event_type": "InfobaseSessionsStartBanOff",
      "description": "Выполненшаг\"РазблокировкаИБ\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "a08cb5a4-c8e1-4f8b-84ca-c4c4b978c0f9",
      "step": "836f3ab7-bf2a-49c9-a09f-d9822bdf45cc",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:16.803282",
      "task": 409,
      "event_type": "StageFinish",
      "description": "Завершенообновлениенаверсию 1.1.3.5",
      "current_version": "1.0.0.0",
      "target_version": "1.1.3.5",
      "stages_planned": null,
      "stage": "a08cb5a4-c8e1-4f8b-84ca-c4c4b978c0f9",
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:39.727673",
      "task": 409,
      "event_type": "StageStart",
      "description": "Запущенообновлениенаверсию 1.3.0.15",
      "current_version": "1.1.3.5",
      "target_version": "1.3.0.15",
      "stages_planned": null,
      "stage": "96cd7728-eaec-42f0-9d3b-46bb5add8108",
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:44.832837",
      "task": 409,
      "event_type": "InfobaseSessionsStartBanOn",
      "description": "Выполненшаг\"БлокировкаИБ\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "96cd7728-eaec-42f0-9d3b-46bb5add8108",
      "step": "59f7c674-9207-49dc-90ba-47db5c222960",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:48.070087",
      "task": 409,
      "event_type": "InfobaseBackup",
      "description": "Выполненшаг\"РезервноекопированиеИБ\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "96cd7728-eaec-42f0-9d3b-46bb5add8108",
      "step": "95bf667c-686d-4314-a97d-49777bf2c335",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:51.295763",
      "task": 409,
      "event_type": "ConfigFileApplication",
      "description": "Выполненшаг\"Применение .cf\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "96cd7728-eaec-42f0-9d3b-46bb5add8108",
      "step": "dc604331-476a-4a22-a663-d2350339f2bd",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:54.708277",
      "task": 409,
      "event_type": "ThinClientStartSSLHandlersActivation",
      "description": "Выполнен шаг \"Применение обработчиков БСП\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "96cd7728-eaec-42f0-9d3b-46bb5add8108",
      "step": "2431f0a5-94c0-4e7d-b65b-725a6a16b284",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:28:58.162267",
      "task": 409,
      "event_type": "InfobaseSessionsStartBanOff",
      "description": "Выполненшаг\"РазблокировкаИБ\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "96cd7728-eaec-42f0-9d3b-46bb5add8108",
      "step": "88f39bb9-fd7d-4715-a215-183fa2ae5b5f",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:00.995453",
      "task": 409,
      "event_type": "StageFinish",
      "description": "Завершенообновлениенаверсию 1.3.0.15",
      "current_version": "1.1.3.5",
      "target_version": "1.3.0.15",
      "stages_planned": null,
      "stage": "96cd7728-eaec-42f0-9d3b-46bb5add8108",
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:03.057782",
      "task": 409,
      "event_type": "StageStart",
      "description": "Запущенообновлениенаверсию 1.5.43.18",
      "current_version": "1.3.0.15",
      "target_version": "1.5.43.18",
      "stages_planned": null,
      "stage": "adbade08-5f74-4a48-b8f5-0f9d6b662a4f",
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:07.816478",
      "task": 409,
      "event_type": "InfobaseSessionsStartBanOn",
      "description": "Выполненшаг\"БлокировкаИБ\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "adbade08-5f74-4a48-b8f5-0f9d6b662a4f",
      "step": "e690aff2-dfec-4d84-81af-5b065bb279ac",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:10.891037",
      "task": 409,
      "event_type": "InfobaseBackup",
      "description": "Выполненшаг\"РезервноекопированиеИБ\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "adbade08-5f74-4a48-b8f5-0f9d6b662a4f",
      "step": "dba23ce2-8001-4179-9dba-b963be5512e7",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:14.048842",
      "task": 409,
      "event_type": "ConfigFileApplication",
      "description": "Выполненшаг\"Применение .cf\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "adbade08-5f74-4a48-b8f5-0f9d6b662a4f",
      "step": "a2ba3c8b-0209-4d24-87e5-7b1b98394c47",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:18.03941",
      "task": 409,
      "event_type": "ThinClientStartSSLHandlersActivation",
      "description": "Выполнен шаг \"Применение обработчиков БСП\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "adbade08-5f74-4a48-b8f5-0f9d6b662a4f",
      "step": "a44d39a9-d1a5-4680-9fb9-3a789f04de08",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:20.992399",
      "task": 409,
      "event_type": "InfobaseSessionsStartBanOff",
      "description": "Выполненшаг\"РазблокировкаИБ\"",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "adbade08-5f74-4a48-b8f5-0f9d6b662a4f",
      "step": "21eca229-37d2-421e-9eed-d184a64e3bde",
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:25.553629",
      "task": 409,
      "event_type": "StageFinish",
      "description": "Завершенообновлениенаверсию 1.5.43.18",
      "current_version": "1.3.0.15",
      "target_version": "1.5.43.18",
      "stages_planned": null,
      "stage": "adbade08-5f74-4a48-b8f5-0f9d6b662a4f",
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:28.041666",
      "task": 409,
      "event_type": "TaskFinish",
      "description": "Завершенозаданиеобновленияс 1.0.0.0 на 1.5.43.18",
      "current_version": "1.0.0.0",
      "target_version": "1.5.43.18",
      "stages_planned": 3,
      "stage": null,
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:31.250177",
      "task": 409,
      "event_type": "Error",
      "description": "Ошибка",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "adbade08-5f74-4a48-b8f5-0f9d6b662a4f",
      "step": "e690aff2-dfec-4d84-81af-5b065bb279ac",
      "infobase": 5,
      "error_code": 303,
      "error_description": "ОшибкаустановкиблокировкиИБ"
    }
  ]
}
```

**Описание полей ответа:**

- `timestamp` – момент события истории обновления задания/этапа/шага; timestamp ISO8601 в формате YYYY-MM-DDTHH:mm:ss.xxxxxx.
- `task` – идентификатор задания обновления.
- `event_type` – тип события задания обновления агента.
- `description` – текстовое описание события задания обновления агента.
- `current_version` – текущая версия конфигурации в формате 1.12.3.154. В зависимости от вида события и прогресса обновления будет принимать разные значения.
- `target_version` - целевая версия конфигурации в формате 1.12.3.154. В зависимости от вида события и прогресса обновления будет принимать разные значения.
- `stages_planned` – запланированное число этапов обновления; имеет смысл только для событий задания.
- `stage` – идентификатор этапа обновления; uuid; генерируется клиентом.
- `step` - идентификатор шага обновления; uuid; генерируется клиентом.
- `infobase` – идентификатор ИБ клиента в сервисе IBUS.
- `error_code` – код ошибки агента обновления "Автоматизатора".
- `error_description` – описание ошибки агента обновления "Автоматизатора"

[См. также описание метода POST /tasks/{task-id}/state](#post-task-state)

**Коды ответа:**

- `4300 [HTTP 200]` – Выполнено успешно
- `4304 [HTTP 200]` - Не найдено (допустимый результат). Возвращается при отсутствии данных истории обновления указанной ИБ.
- `2206 [HTTP 404]` - Подписка не найдена
- `2205 [HTTP 403]` - Токен не валиден
- `2201 [HTTP 400]` - Параметры запроса не валидны
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера. Самая общая ошибка, возвращается во всех прочих случаях.

## <a id="get-update-history">GET /api/v1/subscriptions/{subscription-id}/update-history - Получить краткую историю обновления ИБ</a>

### Описание:

Возвращает историю обновления ИБ в сокращенном варианте. Планируется отображать клиенту в ЛК на сайте.

### URL на тестовой площадке:
`http://192.168.62.6/ibus-test/hs/api/v1/subscriptions/{subscription-id}/update-history`

### Параметры url:

- `subscription-id` – идентификатор подписки в БД сайта; это временное решение.

### Заголовки:

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

### Пример запроса:

```
GET http://192.168.62.6/ibus-test/hs/api/v1/subscriptions/1000000389/update-history
X-Token: KRuJkXYjcpWsSO+x4KTNyGDlRR9/xuu4TWjadjQtse4=
```

### Пример ответа #1:

```json
{
  "code": 4300,
  "details": "Выполнено успешно",
  "result": [
    {
      "timestamp": "2023-06-07T22:27:49.274139",
      "task": 409,
      "event_type": "TaskStart",
      "description": "Запущено задание обновления с 1.0.0.0 на 1.5.43.18",
      "current_version": "1.0.0.0",
      "target_version": "1.5.43.18",
      "stages_planned": 3,
      "stage": null,
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:28.041666",
      "task": 409,
      "event_type": "TaskFinish",
      "description": "Завершено задание обновления с 1.0.0.0 на 1.5.43.18",
      "current_version": "1.0.0.0",
      "target_version": "1.5.43.18",
      "stages_planned": 3,
      "stage": null,
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    }
  ]
}
```

### Пример ответа #2:

```json
{
  "code": 4300,
  "details": "Выполнено успешно",
  "result": [
    {
      "timestamp": "2023-06-07T22:27:49.274139",
      "task": 409,
      "event_type": "TaskStart",
      "description": "Запущено задание обновления с 1.0.0.0 на 1.5.43.18",
      "current_version": "1.0.0.0",
      "target_version": "1.5.43.18",
      "stages_planned": 3,
      "stage": null,
      "step": null,
      "infobase": null,
      "error_code": null,
      "error_description": null
    },
    {
      "timestamp": "2023-06-07T22:29:31.250177",
      "task": 409,
      "event_type": "Error",
      "description": "Ошибка при установке блокировки ИБ",
      "current_version": null,
      "target_version": null,
      "stages_planned": null,
      "stage": "adbade08-5f74-4a48-b8f5-0f9d6b662a4f",
      "step": "e690aff2-dfec-4d84-81af-5b065bb279ac",
      "infobase": 5,
      "error_code": 303,
      "error_description": "Ошибка установки блокировки ИБ"
    }
  ]
}
```

### Описание полей ответа:

- `timestamp` – момент события истории обновления задания/этапа/шага; timestamp ISO8601 в формате YYYY-MM-DDTHH:mm:ss.xxxxxx.
- `task` – идентификатор задания обновления.
- `event_type` – тип события задания обновления агента.
- `description` – текстовое описание события задания обновления агента.
- `current_version` – текущая версия конфигурации в формате 1.12.3.154. В зависимости от вида события и прогресса обновления будет принимать разные значения.
- `target_version` - целевая версия конфигурации в формате 1.12.3.154. В зависимости от вида события и прогресса обновления будет принимать разные значения.
- `stages_planned` – запланированное число этапов обновления; имеет смысл только для событий задания.
- `stage` – идентификатор этапа обновления; uuid; генерируется клиентом.
- `step` - идентификатор шага обновления; uuid; генерируется клиентом.
- `infobase` – идентификатор ИБ клиента в сервисе IBUS.
- `error_code` – код ошибки агента обновления "Автоматизатора".
- `error_description` – описание ошибки агента обновления "Автоматизатора"

[См. также описание метода POST /tasks/{task-id}/state](#post-task-state)

### Коды ответа:

- `4300 [HTTP 200]` – Выполнено успешно
- `4304 [HTTP 200]` - Не найдено (допустимый результат). Возвращается при отсутствии данных истории обновления указанной ИБ.
- `2206 [HTTP 404]` - Подписка не найдена
- `2205 [HTTP 403]` - Токен не валиден
- `2201 [HTTP 400]` - Параметры запроса не валидны
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера. Самая общая ошибка, возвращается во всех прочих случаях.

## <a id="put-subscription">PUT /api/v1/subscriptions - Подписать ИБ на обновления / активировать существующую подписку</a>

### Описание:

Возвращает активность существующей подписке или создает новую при ее отсутствии. В рамках создания подписки возможна авторегистрация клиентов, информационных баз, серверов приложений и серверов СУБД. Авторегистрация конфигураций и версий не производится, они должны быть предварительно созданы в IBUS администратором.

### URL на тестовой площадке:
`http://192.168.62.6/ibus-test/hs/api/v1/subscriptions`

### Заголовки:

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

### Тело запроса:

```json
{
  "params": {
    "ib_name": "",
    "ib_id": null,
    "client_sid": "",
    "configuration_internal_name": "",
    "configuration_version": "",
    "application_server": "",
    "database_server": "",
    "site_id": 0,
    "in_vendor": null,
    "in_conf_name": null
   }
}
```

### Описание **полей** тела **запроса**:

- `"ib_name"` – имя информационной базы
- `"ib_id"` – идентификатор информационной базы в нашем облаке (выделен как отдельное поле от имени временно на переходный период)
- `"client_sid"`– идентификатор клиента в AD / FreeIPA
- `"configuration_internal_name"` – внутреннее имя конфигурации
- `"configuration_version"`– версия конфигурации в формате «1.3.144.25»
- `"application_server"` – имя сервера приложений (сервера 1С)
- `"database_server"` – имя сервера СУБД
- `"site_id"` – идентификатор подписки на сайте. Временный механизм
- `"in_vendor"` – имя поставщика (вендора) конфигурации (ключ параметра не обязательный)
- `"in_conf_name"` – полное имя конфигурации, например, "Бухгалтерия предприятия КОРП, редакция 3.0"  (ключ параметра не обязательный)

### Пример запроса:

```plaintext
PUT http://192.168.62.6/ibus-test/hs/api/v1/subscriptions
X-Token: KRuJkXYjcpWsSO+x4KTNyGDlRR9/xuu4TWjadjQtse4=

{
  "params": {
    "ib_name": "sc123_base03",
    "client_sid": "S-1-5-57-1746378698-72346723-23746723-12345678",
    "configuration_internal_name": "БухгалтерияПредприятия",
    "configuration_version": "3.0.137.39",
    "application_server": "app-host-31",
    "database_server": "db-host-9",
    "site_id": 123,
    "ib_id": "client123_04dae33f-fec4-4b32-a06a-64db92125fc7"
  }
}
```

### Пример **ответа**:

```json
{
  "code": 4300,
  "details": "Выполнено успешно",
  "result": {
    "id": 27,
    "client": 6,
    "infobase": 32,
    "is_active": true,
    "created": "2023-06-08T04:28:15.475638+03:00",
    "updated": "2023-06-08T04:28:15.475638+03:00",
    "priority_update_ban_till": null
  }
}
```

### Описание полей ответа:

- `id` – идентификатор подписки клиента в сервисе IBUS.
- `client` – идентификатор клиента в сервисе IBUS.
- `infobase` – идентификатор базы 1С клиента в сервисе IBUS.
- `is_active` – признак активности подписки клиента в сервисе IBUS.
- `created` – дата создания подписки клиента в сервисе IBUS в формате timestamp ISO8601 в формате YYYY-MM-DDTHH:mm:ss.xxxxxx.
- `updated` – дата последнего обновления подписки клиента в сервисе IBUS в формате timestamp ISO8601 в формате YYYY-MM-DDTHH:mm:ss.xxxxxx.
- `priority_update_ban_till` – дата запрета обновления по подписке клиента в сервисе IBUS.

### Коды ответа:

- `4300 [HTTP 200]` – Выполнено успешно
- `2204 [HTTP 404]` - Не найдено (ошибка). Возвращается, если не удалось найти конфигурацию или версию конфигурации.
- `2205 [HTTP 403]` - Токен не валиден
- `2201 [HTTP 400]` - Параметры запроса не валидны
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера. Самая общая ошибка, возвращается во всех прочих случаях.

---

<!-- ## <a id="put-subscription-inactive">PATCH /api/v1/subscriptions/{ib-name} - Отписать ИБ от обновлений (деактивировать подписку)</a>

### Описание:

**Метод временно заменен на аналогичный на основе идентификатора подписки сайта**

Деактивирует существующую подписку информационной базы на обновления.

URL на тестовой площадке:
`http://192.168.62.6/ibus-test/hs/api/v1/subscriptions/{ib-name}`

Параметры url:

- `ib-name` – имя информационной базы

Заголовки:

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

Пример запроса:

PUT `http://192.168.62.6/ibus-test/hs/api/v1/subscriptions/sc123_base03`
X-Token: KRuJkXYjcpWsSO+x4KTNyGDlRR9/xuu4TWjadjQtse4=

Пример ответа:

```json
{
  "code": 4302,
  "details": "Обновлено",
  "result": {
    "id": 27,
    "client": 6,
    "infobase": 32,
    "is_active": false,
    "created": "2023-06-08T04:28:15.475638+03:00",
    "updated": "2023-06-08T04:49:46.863706+03:00",
    "priority_update_ban_till": null
  }
}
```

Описание полей ответа:

- `id` – идентификатор подписки клиента в сервисе IBUS.
- `client` – идентификатор клиента в сервисе IBUS.
- `infobase` – идентификатор базы 1С клиента в сервисе IBUS.
- `is_active` – признак активности подписки клиента в сервисе IBUS.
- `created` – дата создания подписки клиента в сервисе IBUS в формате timestamp ISO8601 в формате YYYY-MM-DDTHH:mm:ss.xxxxxx.
- `updated` – дата последнего обновления подписки клиента в сервисе IBUS в формате timestamp ISO8601 в формате YYYY-MM-DDTHH:mm:ss.xxxxxx.
- `priority_update_ban_till` – дата запрета обновления по подписке клиента в сервисе IBUS.

Коды ответа:

- `4302 [HTTP 200]` - Обновлено
- `2204 [HTTP 404]` - Не найдено (ошибка). Возвращается, если не удалось найти информационную базу или подписку.
- `2205 [HTTP 403]` - Токен не валиден
- `2201 [HTTP 400]` - Параметры запроса не валидны
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера. Самая общая ошибка, возвращается во всех прочих случаях. -->

## <a id="unsubscribe">PATCH /api/v1/subscriptions/{site-id} - Отписать ИБ от обновления (деактивировать подписку)</a>

### Описание:

Временный вариант метода, будет использоваться до удаления остатков механизма обновления ИБ с сайта. Деактивирует существующую подписку информационной базы на обновления.

### URL на тестовой площадке:
`http://192.168.62.6/ibus-test/hs/api/v1/subscriptions/{site-id}`

### Параметры url:

- `site-id` – идентификатор подписки на сайте

### Заголовки:

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

### Пример запроса:

```plaintext
PATCH http://192.168.62.6/ibus-test/hs/api/v1/subscriptions/63156128
X-Token: KRuJkXYjcpWsSO+x4KTNyGDlRR9/xuu4TWjadjQtse4=
```

### Пример ответа:

```json
{
   "code": 4302,
   "details": "Обновлено",
   "result":    {
      "id": 79143,
      "client": 4689,
      "created": "2024-12-10T14:49:40.92652+03:00",
      "site_id": 63156128,
      "updated": "2025-02-12T16:31:54.601313+03:00",
      "infobase": 61788,
      "is_active": false,
      "priority_update_ban_till": null
   }
}
```

### Описание полей ответа:

- `id` – идентификатор подписки клиента в сервисе IBUS.
- `site_id` – идентификатор подписки клиента на сайте.
- `client` – идентификатор клиента в сервисе IBUS.
- `infobase` – идентификатор базы 1С клиента в сервисе IBUS.
- `is_active` – признак активности подписки клиента в сервисе IBUS.
- `created` – дата создания подписки клиента в сервисе IBUS в формате timestamp ISO8601 в формате YYYY-MM-DDTHH:mm:ss.xxxxxx.
- `updated` – дата последнего обновления подписки клиента в сервисе IBUS в формате timestamp ISO8601 в формате YYYY-MM-DDTHH:mm:ss.xxxxxx.
- `priority_update_ban_till` – дата запрета обновления по подписке клиента в сервисе IBUS.

### Коды ответа:

- `4302 [HTTP 200]` - Обновлено
- `2204 [HTTP 404]` - Не найдено (ошибка). Возвращается, если не удалось найти информационную базу или подписку.
- `2205 [HTTP 403]` - Токен не валиден
- `2201 [HTTP 400]` - Параметры запроса не валидны
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера. Самая общая ошибка, возвращается во всех прочих случаях.

---

## <a id="delete-subscription">DELETE /api/v1/subscriptions/{site-id} - Удалить подписку (служебный метод)</a>

### Описание:

Временный служебный метод, будет использоваться на переходный момент синхронизации остатков механизма обновления ИБ с сайта. Физически удаляет существующую подписку информационной базы на обновления.

### URL на тестовой площадке:
`http://192.168.62.6/m.zhananov_ibus/hs/api/v1/subscriptions/{site-id}`

### Параметры url:

- `site-id` – идентификатор подписки на сайте

### Заголовки:

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

### Пример запроса:

```plaintext
DELETE http://192.168.62.6/m.zhananov_ibus/hs/api/v1/subscriptions/3
X-Token: VlVCuV92TE4PKcIYExn1B3UIlM9myNN2TcqsbOv6q4U=
```

### Примеры ответа:

```json
{
   "code": 4300,
   "details": "Выполнено успешно",
   "result": []
}
```

```json
{
   "code": 2204,
   "details": "Не найдено (ошибка)",
   "result": []
}
```

### Коды ответа:

- `4300 [HTTP 200]` - Выполнено успешно
- `2204 [HTTP 404]` - Не найдено (ошибка). Возвращается, если не удалось найти подписку.
- `2205 [HTTP 403]` - Токен не валиден
- `2201 [HTTP 400]` - Параметры запроса не валидны
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера. Самая общая ошибка, возвращается во всех прочих случаях.

---

## <a id="patch-infobase">PATCH /api/v1/infobases/{ib-name}/ - Изменить свойства информационной базы</a>

### Описание:

На данном этапе служит для изменения свойств информационной базы, а именно сервер СУБД, и сервер приложения

### URL на тестовой площадке:
`http://192.168.62.6/ibus-test/hs/api/v1/infobases/{ib-name}`

### Параметры url:

- `ib-name` – Имя информационной базы

### Заголовки:

- `X-Token` - Токен авторизации, сгенерированный по нашему внутреннему алгоритму.

### Тело запроса:

```json
{
  "params": {
    "application_server": null,
    "database_server": "dbrm-lnx02"
  }
}
```

### Описание полей тела запроса:

- `"application_server"` – Имя сервера приложения 1С
- `"database_server"`– Имя сервера СУБД

### Пример запроса:

```plaintext
PUT http://192.168.62.6/ibus-test/hs/api/v1/infobases/buh_old
X-Token: KRuJkXYjcpWsSO+x4KTNyGDlRR9/xuu4TWjadjQtse4=
```

### Пример **ответа**:

```json
{
  "code": 4302,
  "details": "Обновлено",
  "result": null
}
```

### Коды ответа:

- `4302 [HTTP 200]` - Обновлено
- `2204 [HTTP 404]` - Не найдено (ошибка). Возвращается, если не удалось найти информационную базу.
- `2205 [HTTP 403]` - Токен не валиден
- `2201 [HTTP 400]` - Параметры запроса не валидны
- `2130 [HTTP 500]` - Неизвестная ошибка сервера СУБД.
- `2100 [HTTP 500]` - Неизвестная ошибка сервера. Самая общая ошибка, возвращается во всех прочих случаях.