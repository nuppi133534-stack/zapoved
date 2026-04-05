// Сервис для взаимодействия с Rust ядром через flutter_rust_bridge
// Управляет P2P сетью, передачей файлов и синхронизацией

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../database/database.dart';
import '../database/schema.dart';

// Импорты из сгенерированного кода flutter_rust_bridge
// import 'package:family_p2p_app/rust/frb_generated.dart';
// import 'package:family_p2p_app/rust/api.dart';

/// Модель участника семьи для UI
class FamilyMemberModel {
  final String peerId;
  final String name;
  final bool isOnline;
  final DateTime? lastSeen;

  FamilyMemberModel({
    required this.peerId,
    required this.name,
    required this.isOnline,
    this.lastSeen,
  });

  /// Форматирует время последней активности для отображения
  String get lastSeenFormatted {
    if (lastSeen == null) return 'Неизвестно';
    
    final now = DateTime.now();
    final diff = now.difference(lastSeen!);
    
    if (diff.inMinutes < 1) return 'Только что';
    if (diff.inHours < 1) return '${diff.inMinutes} мин. назад';
    if (diff.inDays < 1) return '${diff.inHours} ч. назад';
    return '${diff.inDays} дн. назад';
  }
}

/// Модель файла для отображения прогресса загрузки
class FileTransferModel {
  final String fileId;
  final String senderPeerId;
  final String senderName;
  final String filename;
  final int totalSize;
  final int downloadedBytes;
  final FileTransferStatus status;
  final double progress;

  FileTransferModel({
    required this.fileId,
    required this.senderPeerId,
    required this.senderName,
    required this.filename,
    required this.totalSize,
    required this.downloadedBytes,
    required this.status,
    required this.progress,
  });

  /// Форматирует размер файла для отображения
  static String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes Б';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} КБ';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} МБ';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} ГБ';
  }

  /// Прогресс в процентах
  String get progressPercent => '${(progress * 100).toStringAsFixed(1)}%';
}

/// Статус передачи файла
enum FileTransferStatus {
  pending,
  downloading,
  completed,
  error,
  paused,
}

/// Сервис управления P2P сетью
class P2PService extends ChangeNotifier {
  final AppDatabase _db;
  
  // Состояние сервиса
  bool _isInitialized = false;
  String? _myPeerId;
  String _username = 'Unknown';
  
  // Списки данных
  List<FamilyMemberModel> _familyMembers = [];
  List<FileTransferModel> _activeDownloads = [];
  
  // Stream контроллер для прогресса загрузки
  final _fileProgressController = StreamController<FileTransferModel>.broadcast();

  P2PService(this._db, {String username = 'Unknown'}) : _username = username;

  /// Инициализирует P2P узел
  /// Генерирует ключи Ed25519 и запускает сеть Iroh
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // В реальной реализации:
      // 1. Создаем NodeConfig
      // 2. Вызываем P2PNode.new(config)
      // 3. Вызываем initialize_network()
      
      // Симуляция инициализации
      await Future.delayed(const Duration(milliseconds: 500));
      
      _myPeerId = 'simulated_peer_id_' + DateTime.now().millisecondsSinceEpoch.toString();
      _isInitialized = true;
      
      // Загружаем участников из БД
      await _loadFamilyMembers();
      
      notifyListeners();
      debugPrint('P2P сервис инициализирован. PeerID: $_myPeerId');
    } catch (e) {
      debugPrint('Ошибка инициализации P2P: $e');
      rethrow;
    }
  }

  /// Получает мой PeerID
  String? get myPeerId => _myPeerId;

  /// Проверка инициализации
  bool get isInitialized => _isInitialized;

  /// Список участников семьи
  List<FamilyMemberModel> get familyMembers => List.unmodifiable(_familyMembers);

  /// Активные загрузки
  List<FileTransferModel> get activeDownloads => List.unmodifiable(_activeDownloads);

  /// Stream для получения обновлений прогресса загрузки
  Stream<FileTransferModel> get fileProgressStream => _fileProgressController.stream;

  /// Загружает участников семьи из БД
  Future<void> _loadFamilyMembers() async {
    final members = await _db.getAllFamilyMembers();
    _familyMembers = members.map((m) => FamilyMemberModel(
      peerId: m.peerId,
      name: m.name,
      isOnline: m.isOnline,
      lastSeen: m.lastSeen != null 
          ? DateTime.fromMillisecondsSinceEpoch(m.lastSeen!) 
          : null,
    )).toList();
  }

  /// Генерирует билет подключения для добавления в семью
  /// Возвращает строку для кодирования в QR-код
  Future<String> generateConnectionTicket() async {
    if (!_isInitialized) {
      throw StateError('P2P сервис не инициализирован');
    }

    // В реальной реализации:
    // return await node.generateConnectionTicket();
    
    // Симуляция
    await Future.delayed(const Duration(milliseconds: 200));
    return 'iroh-ticket-$_myPeerId-${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Добавляет участника семьи по билету
  Future<void> addFamilyMember(String ticket, String name) async {
    if (!_isInitialized) {
      throw StateError('P2P сервис не инициализирован');
    }

    try {
      // В реальной реализации:
      // 1. Парсим билет для получения peerId
      // 2. Вызываем node.addFamilyMember(peerId, name, ticket)
      // 3. Сохраняем в БД
      
      final peerId = 'peer_from_ticket_${DateTime.now().millisecondsSinceEpoch}';
      
      await _db.addFamilyMember(FamilyMemberInsert(
        peerId: peerId,
        name: name,
        addedAt: DateTime.now().millisecondsSinceEpoch,
      ));
      
      await _loadFamilyMembers();
      notifyListeners();
      
      debugPrint('Добавлен участник семьи: $name ($peerId)');
    } catch (e) {
      debugPrint('Ошибка добавления участника: $e');
      rethrow;
    }
  }

  /// Отправляет файл участнику
  Future<String> sendFile(String peerId, String filePath, String filename) async {
    if (!_isInitialized) {
      throw StateError('P2P сервис не инициализирован');
    }

    // В реальной реализации:
    // return await node.sendFile(peerId, filePath, filename);
    
    // Симуляция
    final fileId = 'file_${DateTime.now().millisecondsSinceEpoch}';
    debugPrint('Отправка файла $filename пиру $peerId. ID: $fileId');
    
    return fileId;
  }

  /// Обрабатывает входящее событие прогресса загрузки
  void handleFileProgressEvent(Map<String, dynamic> event) {
    final model = FileTransferModel(
      fileId: event['file_id'] as String,
      senderPeerId: event['sender_peer_id'] as String,
      senderName: _getSenderName(event['sender_peer_id'] as String),
      filename: event['filename'] as String,
      totalSize: event['total_size'] as int,
      downloadedBytes: event['downloaded_bytes'] as int,
      status: _parseStatus(event['status'] as String),
      progress: event['downloaded_bytes'] as int / event['total_size'] as int,
    );

    _activeDownloads = [
      ..._activeDownloads.where((d) => d.fileId != model.fileId),
      model,
    ];

    _fileProgressController.add(model);
    notifyListeners();

    if (model.status == FileTransferStatus.completed ||
        model.status == FileTransferStatus.error) {
      // Удаляем из активных загрузок после завершения
      Future.delayed(const Duration(seconds: 5), () {
        _activeDownloads.removeWhere((d) => d.fileId == model.fileId);
        notifyListeners();
      });
    }
  }

  String _getSenderName(String peerId) {
    final member = _familyMembers.firstWhere(
      (m) => m.peerId == peerId,
      orElse: () => FamilyMemberModel(
        peerId: peerId,
        name: 'Неизвестный',
        isOnline: false,
      ),
    );
    return member.name;
  }

  FileTransferStatus _parseStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending': return FileTransferStatus.pending;
      case 'downloading': return FileTransferStatus.downloading;
      case 'completed': return FileTransferStatus.completed;
      case 'error': return FileTransferStatus.error;
      case 'paused': return FileTransferStatus.paused;
      default: return FileTransferStatus.pending;
    }
  }

  @override
  void dispose() {
    _fileProgressController.close();
    super.dispose();
  }
}
