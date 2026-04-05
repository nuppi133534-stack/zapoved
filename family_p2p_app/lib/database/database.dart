// Менеджер базы данных на базе Drift
// Управляет локальным хранилищем SQLite для маппинга PeerID -> Имя
// и хранения истории передачи файлов

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

import 'schema.dart';

part 'database.g.dart';

/// Главный класс базы данных приложения
@DriftDatabase(tables: [FamilyMembers, FileHistory, ChatMessages, AppSettings])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  /// Получает всех участников семьи из БД
  Future<List<FamilyMember>> getAllFamilyMembers() async {
    return (select(familyMembers)..orderBy([
      (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
    ])).get();
  }

  /// Добавляет нового участника семьи
  Future<int> addFamilyMember(FamilyMemberInsert member) async {
    return into(familyMembers).insert(member);
  }

  /// Обновляет статус онлайн участника
  Future<void> updateMemberOnlineStatus(String peerId, bool isOnline) async {
    await (update(familyMembers)..where((t) => t.peerId.equals(peerId)))
        .write(FamilyMembersCompanion(
      isOnline: Value(isOnline),
      lastSeen: Value(DateTime.now().millisecondsSinceEpoch),
    ));
  }

  /// Получает историю файлов для конкретного участника
  Future<List<FileRecord>> getFileHistoryForPeer(String peerId) async {
    return (select(fileHistory)
          ..where((t) => t.peerId.equals(peerId))
          ..orderBy([
            (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .get();
  }

  /// Добавляет запись о файле в историю
  Future<int> addFileRecord(FileRecordInsert record) async {
    return into(fileHistory).insert(record);
  }

  /// Обновляет статус загрузки файла
  Future<void> updateFileStatus(String fileId, String status, {String? errorMessage}) async {
    await (update(fileHistory)..where((t) => t.fileId.equals(fileId)))
        .write(FileHistoryCompanion(
      status: Value(status),
      errorMessage: errorMessage != null ? Value(errorMessage) : const Value.absent(),
      completedAt: status == 'completed' 
          ? Value(DateTime.now().millisecondsSinceEpoch) 
          : const Value.absent(),
    ));
  }

  /// Получает все входящие файлы со статусом загрузки
  Future<List<FileRecord>> getActiveDownloads() async {
    return (select(fileHistory)
          ..where((t) => t.isIncoming.equals(true) & t.status.equals('downloading'))
          ..orderBy([
            (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .get();
  }

  /// Сохраняет настройку приложения
  Future<void> saveSetting(String key, String value) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await into(appSettings).insertOnConflictUpdate(AppSettingsCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(now),
    ));
  }

  /// Получает настройку по ключу
  Future<String?> getSetting(String key) async {
    final result = await (select(appSettings)..where((t) => t.key.equals(key))).getSingleOrNull();
    return result?.value;
  }

  /// Очищает базу данных (для сброса настроек)
  Future<void> clearAllData() async {
    await transaction(() async {
      await delete(fileHistory).go();
      await delete(chatMessages).go();
      // Не удаляем familyMembers при сбросе, только историю
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'family_p2p.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
