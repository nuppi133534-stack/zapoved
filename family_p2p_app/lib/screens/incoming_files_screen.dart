// Экран входящих файлов с прогресс-барами загрузки
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/p2p_service.dart';

/// Экран отображения активных и завершенных загрузок
class IncomingFilesScreen extends StatelessWidget {
  const IncomingFilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Входящие файлы'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Consumer<P2PService>(
        builder: (context, p2pService, child) {
          final downloads = p2pService.activeDownloads;

          if (downloads.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.download_off, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text(
                    'Нет активных загрузок',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Файлы от участников семьи\nпоявятся здесь автоматически',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: downloads.length,
            itemBuilder: (context, index) {
              final download = downloads[index];
              return _DownloadCard(download: download);
            },
          );
        },
      ),
    );
  }
}

/// Карточка отдельной загрузки с прогресс-баром
class _DownloadCard extends StatelessWidget {
  final FileTransferModel download;

  const _DownloadCard({required this.download});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _getFileIcon(download.filename),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        download.filename,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'От: ${download.senderName}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildStatusWidget(),
              ],
            ),
            const SizedBox(height: 12),
            // Прогресс-бар
            LinearProgressIndicator(
              value: download.progress,
              backgroundColor: Colors.grey[200],
              valueColor: _getProgressColor(),
              minHeight: 8,
            ),
            const SizedBox(height: 8),
            // Информация о размере и прогрессе
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${FileTransferModel.formatSize(download.downloadedBytes)} / '
                  '${FileTransferModel.formatSize(download.totalSize)}',
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 12,
                  ),
                ),
                Text(
                  download.progressPercent,
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            // Кнопки управления для завершенных/ошибочных загрузок
            if (download.status == FileTransferStatus.completed ||
                download.status == FileTransferStatus.error)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (download.status == FileTransferStatus.error)
                      TextButton.icon(
                        onPressed: () {
                          // TODO: Повторить загрузку
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Повторная загрузка...')),
                          );
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Повторить'),
                      ),
                    if (download.status == FileTransferStatus.completed)
                      TextButton.icon(
                        onPressed: () {
                          // TODO: Открыть файл
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Открытие файла...')),
                          );
                        },
                        icon: const Icon(Icons.folder_open),
                        label: const Text('Открыть'),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Иконка в зависимости от типа файла
  Widget _getFileIcon(String filename) {
    final extension = filename.split('.').last.toLowerCase();
    
    IconData iconData;
    Color iconColor;

    if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic'].contains(extension)) {
      iconData = Icons.image;
      iconColor = Colors.blue;
    } else if (['mp4', 'mov', 'avi', 'mkv', 'webm'].contains(extension)) {
      iconData = Icons.videocam;
      iconColor = Colors.red;
    } else if (['pdf', 'doc', 'docx', 'txt'].contains(extension)) {
      iconData = Icons.description;
      iconColor = Colors.orange;
    } else {
      iconData = Icons.insert_drive_file;
      iconColor = Colors.grey;
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(iconData, color: iconColor),
    );
  }

  /// Виджет статуса
  Widget _buildStatusWidget() {
    switch (download.status) {
      case FileTransferStatus.pending:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'Ожидание',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        );
      
      case FileTransferStatus.downloading:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.blue[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 4),
              Text(
                'Загрузка',
                style: TextStyle(fontSize: 12, color: Colors.blue),
              ),
            ],
          ),
        );
      
      case FileTransferStatus.completed:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.green[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle, size: 16, color: Colors.green),
              SizedBox(width: 4),
              Text(
                'Готово',
                style: TextStyle(fontSize: 12, color: Colors.green),
              ),
            ],
          ),
        );
      
      case FileTransferStatus.error:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.red[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error, size: 16, color: Colors.red),
              SizedBox(width: 4),
              Text(
                'Ошибка',
                style: TextStyle(fontSize: 12, color: Colors.red),
              ),
            ],
          ),
        );
      
      case FileTransferStatus.paused:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.orange[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.pause, size: 16, color: Colors.orange),
              SizedBox(width: 4),
              Text(
                'Пауза',
                style: TextStyle(fontSize: 12, color: Colors.orange),
              ),
            ],
          ),
        );
    }
  }

  /// Цвет прогресс-бара в зависимости от статуса
  Animation<Color>? _getProgressColor() {
    switch (download.status) {
      case FileTransferStatus.downloading:
        return AlwaysStoppedAnimation(Colors.blue);
      case FileTransferStatus.completed:
        return AlwaysStoppedAnimation(Colors.green);
      case FileTransferStatus.error:
        return AlwaysStoppedAnimation(Colors.red);
      default:
        return AlwaysStoppedAnimation(Colors.grey);
    }
  }
}
