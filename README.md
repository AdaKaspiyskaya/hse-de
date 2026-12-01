
## Источник данных

Название: DummyJSON Products.
Тип источника: REST API (8 пункт).
URL: https://dummyjson.com/products


Источник содержит синтетический каталог товаров: названия, категории, бренды, цены, скидки, рейтинги и остатки на складе

### Данные

| Поле | Тип в JSON | Описание |

| id | integer | Уникальный идентификатор товара |
| title | string | Название товара |
| category | string | Категория |
| brand | string, может отсутствовать | Бренд |
| price | number | Цена |
| discountPercentage | number | Скидка в процентах |
| rating | number | Рейтинг |
| stock | integer | Остаток на складе |
| meta.updatedAt | string (дата и время ISO 8601) | Время последнего изменения |

Пример одного товара — только используемые поля:

```json
{
  "id": 1,
  "title": "Essence Mascara Lash Princess",
  "category": "beauty",
  "brand": "Essence",
  "price": 9.99,
  "discountPercentage": 10.48,
  "rating": 2.56,
  "stock": 99,
  "meta": {
    "updatedAt": "2026-05-23T11:27:41.868Z"
  }
}
```

### Объём данных

На момент проверки API возвращает 194 товара


### Обоснование выбора

Я выбрала этот источник, поскольку он доступен без регистрации и позволяет реализовать получение данных из REST API с пагинацией. Данные подходят для преобразований: приведения типов, проверки
значений и расчёта цены товара с учётом скидки


## Результат выполнения

Из API получено 194 товара. После преобразования в PostgreSQL
загружено 194 строки. Все идентификаторы уникальны.

Повторный запуск ноутбука сверху вниз завершился без ошибок:
количество строк осталось равным 194, дубли не появились.

![Результат выполнения ETL](screenshots/result.png)


## Целевая таблица

Данные загружаются в таблицу `staging.products` в PostgreSQL.
Каждая строка соответствует одному товару.

| Поле | Тип PostgreSQL | Описание |

| product_id | INTEGER, PRIMARY KEY | Уникальный ID товара |
| title | TEXT, NOT NULL | Название |
| category | TEXT, NOT NULL | Категория |
| brand | TEXT | Бренд, допускается NULL |
| price | NUMERIC(12,2), NOT NULL | Исходная цена |
| discount_pct | NUMERIC(5,2), NOT NULL | Скидка в процентах |
| discounted_price | NUMERIC(12,2), NOT NULL | Рассчитанная цена со скидкой |
| rating | NUMERIC(3,2), NOT NULL | Рейтинг |
| stock | INTEGER, NOT NULL | Остаток на складе |
| source_updated_at | TIMESTAMPTZ, NOT NULL | Время изменения в источнике |
| loaded_at | TIMESTAMPTZ, NOT NULL | Время загрузки, заполняется автоматически |

## Архитектура пайплайна

```mermaid
flowchart LR
    A[DummyJSON REST API] --> B[Extract: получение всех страниц]
    B --> C[Transform: очистка и расчёт цены со скидкой]
    C --> D[Load: запись в PostgreSQL]
    D --> E[(staging.products)]
```

ETL выполняется в Jupyter Notebook. Jupyter и PostgreSQL запускаются
в контейнерах через Docker Compose.

Данные загружаются по схеме `TRUNCATE + INSERT` в одной транзакции.
Повторный запуск заменяет содержимое таблицы без создания дублей.
При ошибке записи транзакция откатывается.




## Как запустить

Требуются Git и запущенный Docker Desktop с Linux-контейнерами.

### 1. Скачать репозиторий

```powershell
git clone https://github.com/YOUR_LOGIN/YOUR_REPOSITORY.git hw-1
cd hw-1
```

### 2. Подготовить настройки

```powershell
Copy-Item .env.example .env
```

В `.env` задать собственные значения `POSTGRES_PASSWORD`
и `JUPYTER_TOKEN`.

### 3. Запустить контейнеры

```powershell
docker compose up -d --build
docker compose ps
```

При первом запуске PostgreSQL автоматически создаёт схему
и таблицу из `init/init.sql`.

### 4. Выполнить ETL

Открыть http://localhost:8888/lab и ввести `JUPYTER_TOKEN` из `.env`.
Открыть `notebooks/etl.ipynb`, выбрать
**Kernel → Restart Kernel and Run All Cells** и дождаться завершения.

Последняя ячейка выводит количество записей и первые пять товаров.

### 5. Проверить количество строк из терминала

При стандартных значениях пользователя и базы из `.env.example`:

```powershell
docker compose exec postgres psql -U etl_user -d etl_homework -c "SELECT COUNT(*) FROM staging.products;"
```

### 6. Остановить контейнеры

```powershell
docker compose down
```

Данные PostgreSQL сохраняются в Docker volume.


## Вывод последней ячейки

### Результат выполнения

| Проверка | Результат |
|---|---:|
| Получено товаров из API | 194 |
| Строк после преобразования | 194 |
| Строк в PostgreSQL — `COUNT(*)` | 194 |
| Уникальных `product_id` | 194 |

### Первые пять товаров в PostgreSQL

| ID | Название | Категория | Цена | Скидка, % | Цена со скидкой | Рейтинг | Остаток |
|---:|---|---|---:|---:|---:|---:|---:|
| 1 | Essence Mascara Lash Princess | beauty | 9.99 | 10.48 | 8.94 | 2.56 | 99 |
| 2 | Eyeshadow Palette with Mirror | beauty | 19.99 | 18.19 | 16.35 | 2.86 | 34 |
| 3 | Powder Canister | beauty | 14.99 | 9.84 | 13.51 | 4.64 | 89 |
| 4 | Red Lipstick | beauty | 12.99 | 12.16 | 11.41 | 4.36 | 91 |
| 5 | Red Nail Polish | beauty | 8.99 | 11.44 | 7.96 | 4.32 | 79 |

Проверка пройдена: загружено 194 строки, дублей нет.
При повторном запуске количество строк осталось равным 194.


## Что можно улучшить

- Сохранять исходные ответы API для повторной обработки
- Сохранять некорректные строки отдельно с указанием причины ошибки
- Добавить автоматические проверки преобразований данных