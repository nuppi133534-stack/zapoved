// Схема базы данных SQLite через Drift
// Хранит информацию об участниках семьи и историю передачи файлов

import 'package:drift/drift.dart';

/// Таблица участников семьи
/// Сопоставляет PeerID с человеческим именем
class FamilyMembers extends Table {
  /// Внутренний ID записи (автоинкремент)
  IntColumn get id => integer().autoIncrement()();
  
  /// PeerID участника (публичный ключ Ed25519 в hex формате)
  /// Уникальный идентификатор узла в P2P сети
  TextColumn get peerId => text().withLength(min: 64, max: 64).unique()();
  
  /// Отображаемое имя (Вова Младший, Катя, и т.д.)
  TextColumn get name => text().withLength(min: 1, max: 100)();
  
  /// Время первого добавления в контакты (Unix timestamp в миллисекундах)
  IntColumn get addedAt => integer()();
  
  /// Время последней активности (Unix timestamp в миллисекундах)
  IntColumn get lastSeen => integer().nullable()();
  
  /// Статус: онлайн ли участник сейчас
  BoolColumn get isOnline => boolean().withDefault(const Constant(false))();
  
  /// Аватарка (локальный путь к файлу)
  TextColumn get avatarPath => text().nullable()();
  
  /// Заметки об участнике
  TextColumn get notes => text().nullable()();
}

/// Таблица истории передачи файлов
class FileHistory extends Table {
  /// Внутренний ID записи
  IntColumn get id => integer().autoIncrement()();
  
  /// Уникальный идентификатор файла (UUID)
  TextColumn get fileId => text().withLength(min: 36, max: 36).unique()();
  
  /// PeerID отправителя или получателя
  TextColumn get peerId => text().references(FamilyMembers, #peerId)();
  
  /// Имя файла
  TextColumn get filename => text()();
  
  /// MIME тип файла (image/jpeg, video/mp4, и т.д.)
  TextColumn get mimeType => text()();
  
  /// Размер файла в байтах
  IntColumn get size => integer()();
  
  /// Это входящий (true) или исходящий (false) файл
  BoolColumn get isIncoming => boolean()();
  
  /// Статус передачи: pending, downloading, completed, error, paused
  TextColumn get status => text()();
  
  /// Хеш BLAKE3 для проверки целостности файла
  TextColumn get blake3Hash => text().withLength(min: 64, max: 64)();
  
  /// Время создания записи (Unix timestamp в миллисекундах)
  IntColumn get createdAt => integer()();
  
  /// Время завершения передачи (если завершено)
  IntColumn get completedAt => integer().nullable()();
  
  /// Локальный путь к файлу (если загружен)
  TextColumn get localPath => text().nullable()();
  
  /// Количество перезапросов чанков (для статистики качества связи)
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  
  /// Описание ошибки (если статус = error)
  TextColumn get errorMessage => text().nullable()();
}

/// Таблица сообщений чата (синхронизируется через iroh-docs CRDT)
class ChatMessages extends Table {
  /// Внутренний ID
  IntColumn get id => integer().autoIncrement()();
  
  /// Уникальный ID сообщения (UUID)
  TextColumn get messageId => text().withLength(min: 36, max: 36).unique()();
  
  /// PeerID отправителя
  TextColumn get senderPeerId => text().references(FamilyMembers, #peerId)();
  
  /// Тип сообщения: text, image, video, system
  TextColumn get messageType => text()();
  
  /// Содержимое сообщения (текст или путь к медиа)
  TextColumn get content => text()();
  
  /// Время отправки (Unix timestamp в миллисекундах)
  IntColumn get timestamp => integer()();
  
  /// Статус доставки: sent, delivered, read
  TextColumn get deliveryStatus => text().withDefault(const Constant('sent'))();
  
  /// ID документа iroh-docs для CRDT синхронизации
  TextColumn get irohDocId => text().nullable()();
}

/// Таблица настроек приложения
class AppSettings extends Table {
  /// Ключ настройки (уникальный)
  TextColumn get key => text().withLength(min: 1, max: 100).unique()();
  
  /// Значение настройки (JSON строка)
  TextColumn get value => text()();
  
  /// Время последнего изменения
  IntColumn get updatedAt => integer()();
}

// Data classes для работы с таблицами

@DataClassName('FamilyMember')
class FamilyMemberInsert extends Insertable<FamilyMembers> {
  final String peerId;
  final String name;
  final int addedAt;
  final int? lastSeen;
  final bool isOnline;
  final String? avatarPath;
  final String? notes;

  FamilyMemberInsert({
    required this.peerId,
    required this.name,
    required this.addedAt,
    this.lastSeen,
    this.isOnline = false,
    this.avatarPath,
    this.notes,
  });
}

@DataClassName('FileRecord')
class FileRecordInsert extends Insertable<FileHistory> {
  final String fileId;
  final String peerId;
  final String filename;
  final String mimeType;
  final int size;
  final bool isIncoming;
  final String status;
  final String blake3Hash;
  final int createdAt;
  final int? completedAt;
  final String? localPath;
  final int retryCount;
  final String? errorMessage;

  FileRecordInsert({
    required this.fileId,
    required this.peerId,
    required this.filename,
    required this.mimeType,
    required this.size,
    required this.isIncoming,
    required this.status,
    required this.blake3Hash,
    required this.createdAt,
    this.completedAt,
    this.localPath,
    this.retryCount = 0,
    this.errorMessage,
  });
}
