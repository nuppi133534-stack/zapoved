# Семейное P2P-приложение для обмена фото и видео

Приложение для прямого обмена файлами между членами семьи без центральных серверов, используя технологию Iroh (децентрализованная сеть с NAT traversal).

## Пользователи
- Вова Младший
- Катя  
- Вова Старший
- Миша

## Архитектура проекта

```
family_p2p_app/
├── lib/                          # Flutter код
│   ├── main.dart                 # Точка входа
│   ├── database/
│   │   ├── schema.dart           # Схема SQLite (Drift)
│   │   └── database.dart         # Менеджер БД
│   ├── services/
│   │   └── p2p_service.dart      # Сервис P2P сети
│   ├── screens/
│   │   ├── home_screen.dart      # Главный экран с контактами
│   │   ├── incoming_files_screen.dart  # Экран загрузок
│   │   └── add_member_screen.dart      # Добавление участника
│   └── models/                   # Модели данных
├── rust/                         # Rust ядро
│   ├── Cargo.toml
│   └── src/
│       ├── lib.rs                # Основной модуль P2PNode
│       ├── network.rs            # NetworkManager (Iroh)
│       ├── storage.rs            # Хранилище
│       ├── crypto.rs             # Криптография
│       └── models.rs             # Модели
└── pubspec.yaml
```

## Технологии

### Сетевой стек (Rust)
- **Iroh** - децентрализованная сеть с built-in NAT traversal
- **UDP Hole Punching** - для прямых подключений за мобильными брандмауэрами
- **DERP реле** - резервный канал через TURN-подобные серверы
- **Ed25519** - генерация пары ключей для каждого устройства
- **BLAKE3** - проверка целостности чанков файлов
- **Noise Protocol** - шифрование транспортного уровня

### Flutter UI
- **flutter_rust_bridge v2.0** - мост между Dart и Rust
- **Drift** - реактивная SQLite база данных
- **Provider** - управление состоянием
- **Stream** - потоковая передача прогресса загрузки

## Ключевые функции

### 1. Децентрализованная идентификация (DID)
Каждое устройство при первом запуске генерирует пару ключей Ed25519:
- Секретный ключ хранится локально в защищенном хранилище
- Публичный ключ = PeerID (отображается в hex формате)

### 2. Добавление в семью через QR-коды
- Устройство генерирует Endpoint Ticket (строка подключения)
- Ticket кодируется в QR-код
- Другой участник сканирует QR и отправляет запрос на подключение
- После подтверждения участники видят друг друга в сети

### 3. Передача файлов чанками
- Файлы разбиваются на фрагменты по 1 МБ
- Каждый чанк хешируется через BLAKE3
- Получатель проверяет целостность каждого чанка
- При обрыве связи - автоматическая докачка с места разрыва

### 4. Синхронизация состояния через CRDT
- iroh-docs используется для синхронизации истории сообщений
- Конфликты разрешаются автоматически
- Все 4 участника видят согласованное состояние

### 5. Фоновый режим
- **Android**: Foreground Service для работы узла в фоне
- **iOS**: Push-to-wake схема (требуется внешний push-сервис для пробуждения)

## Безопасность

1. **Транспортный уровень**: Noise Protocol Framework для E2E шифрования
2. **Аутентификация**: Подпись всех сообщений секретным ключом Ed25519
3. **Целостность**: BLAKE3 хеш для каждого чанка файла
4. **Защита от MITM**: PeerID fingerprint при первом подключении

## Сборка и запуск

### Требования
- Flutter SDK >= 3.0
- Rust >= 1.70
- cargo-expand, flutter_rust_bridge_generator

### Установка зависимостей
```bash
# Flutter
cd family_p2p_app
flutter pub get

# Rust
cd rust
cargo build --release

# Генерация моста
flutter_rust_bridge_generator generate
```

### Запуск
```bash
flutter run
```

## Структура базы данных (SQLite/Drift)

### Таблица `family_members`
- `peer_id` TEXT UNIQUE - публичный ключ Ed25519
- `name` TEXT - отображаемое имя
- `is_online` BOOLEAN
- `last_seen` INTEGER - timestamp

### Таблица `file_history`
- `file_id` TEXT UNIQUE
- `peer_id` TEXT REFERENCES family_members
- `filename` TEXT
- `size` INTEGER
- `is_incoming` BOOLEAN
- `status` TEXT (pending/downloading/completed/error)
- `blake3_hash` TEXT
- `local_path` TEXT

## Лицензия
© 2024 Семейное приложение
