// Главный экран приложения со списком контактов семьи
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/p2p_service.dart';
import '../database/database.dart';
import 'incoming_files_screen.dart';
import 'add_member_screen.dart';

/// Главный экран с контактами семьи
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Семья P2P'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          // Кнопка входящих файлов с индикатором
          StreamBuilder<FileTransferModel>(
            stream: context.watch<P2PService>().fileProgressStream,
            builder: (context, snapshot) {
              final hasDownloads = context.watch<P2PService>().activeDownloads.isNotEmpty;
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.download),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const IncomingFilesScreen(),
                        ),
                      );
                    },
                    tooltip: 'Входящие файлы',
                  ),
                  if (hasDownloads)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Text(
                          '',
                          style: TextStyle(color: Colors.white, fontSize: 0),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          _ContactsTab(),
          _HistoryTab(),
          _SettingsTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people),
            label: 'Контакты',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'История',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings),
            label: 'Настройки',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddMemberScreen()),
          );
        },
        tooltip: 'Добавить участника',
        child: const Icon(Icons.qr_code_scanner),
      ),
    );
  }
}

/// Вкладка со списком контактов
class _ContactsTab extends StatelessWidget {
  const _ContactsTab();

  @override
  Widget build(BuildContext context) {
    final p2pService = context.watch<P2PService>();
    final members = p2pService.familyMembers;

    if (!p2pService.isInitialized) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Инициализация P2P сети...'),
          ],
        ),
      );
    }

    if (members.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              'Нет участников семьи',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            const Text(
              'Отсканируйте QR-код другого участника,\nчтобы добавить его в семью',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await p2pService.initialize();
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: members.length,
        itemBuilder: (context, index) {
          final member = members[index];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: member.isOnline ? Colors.green : Colors.grey,
                child: Text(
                  member.name[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              title: Text(member.name),
              subtitle: Text(
                member.isOnline ? 'Онлайн' : member.lastSeenFormatted,
                style: TextStyle(
                  color: member.isOnline ? Colors.green : Colors.grey,
                  fontWeight: member.isOnline ? FontWeight.bold : null,
                ),
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'send_file') {
                    _showSendFilePicker(context, member);
                  } else if (value == 'show_qr') {
                    _showMyQRCode(context);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'send_file',
                    child: Row(
                      children: [
                        Icon(Icons.attach_file),
                        SizedBox(width: 8),
                        Text('Отправить файл'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'show_qr',
                    child: Row(
                      children: [
                        Icon(Icons.qr_code),
                        SizedBox(width: 8),
                        Text('Мой QR-код'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showSendFilePicker(BuildContext context, FamilyMemberModel member) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Фото'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Выбрать фото и отправить
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Выберите фото для отправки')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Видео'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Выбрать видео и отправить
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Выберите видео для отправки')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showMyQRCode(BuildContext context) {
    final p2pService = context.read<P2PService>();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ваш QR-код'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Отсканируйте этот код другим устройством,\nчтобы добавить вас в семью',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              width: 200,
              height: 200,
              color: Colors.grey[200],
              child: FutureBuilder<String>(
                future: p2pService.generateConnectionTicket(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Center(child: Icon(Icons.error));
                  }
                  // Здесь будет QR-код из snapshot.data
                  return Center(
                    child: Text(
                      'QR-код для:\n${p2pService.myPeerId ?? "загрузка..."}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }
}

/// Вкладка истории передач
class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            'История пуста',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

/// Вкладка настроек
class _SettingsTab extends StatelessWidget {
  const _SettingsTab();

  @override
  Widget build(BuildContext context) {
    final p2pService = context.watch<P2PService>();
    
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.person),
            ),
            title: Text(p2pService.isInitialized 
                ? p2pService.myPeerId?.substring(0, 16) + '...' 
                : 'Не инициализирован'),
            subtitle: const Text('Ваш PeerID'),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Настройки',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        SwitchListTile(
          title: const Text('Загружать только по Wi-Fi'),
          subtitle: const Text('Экономия мобильного трафика'),
          value: false,
          onChanged: (value) {
            // TODO: Сохранить настройку
          },
        ),
        SwitchListTile(
          title: const Text('Уведомления'),
          subtitle: const Text('Показывать уведомления о новых файлах'),
          value: true,
          onChanged: (value) {
            // TODO: Сохранить настройку
          },
        ),
        const Divider(height: 32),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('О приложении'),
          subtitle: const Text('Версия 1.0.0'),
          onTap: () {
            showAboutDialog(
              context: context,
              applicationName: 'Семья P2P',
              applicationVersion: '1.0.0',
              applicationLegalese: '© 2024 Семейное приложение',
            );
          },
        ),
      ],
    );
  }
}
