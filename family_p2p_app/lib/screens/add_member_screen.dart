// Экран добавления участника семьи через сканирование QR-кода
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/p2p_service.dart';

/// Экран добавления нового участника семьи
class AddMemberScreen extends StatefulWidget {
  const AddMemberScreen({super.key});

  @override
  State<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends State<AddMemberScreen> {
  final _nameController = TextEditingController();
  final _ticketController = TextEditingController();
  bool _isScanning = false;

  @override
  void dispose() {
    _nameController.dispose();
    _ticketController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Добавить участника'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Инструкция
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue[700]),
                        const SizedBox(width: 8),
                        Text(
                          'Как добавить участника',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[900],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '1. Попросите участника показать QR-код\n'
                      '2. Отсканируйте код или введите билет вручную\n'
                      '3. Введите имя для отображения\n'
                      '4. Нажмите "Добавить"',
                      style: TextStyle(color: Colors.black87),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Кнопка сканирования QR
            ElevatedButton.icon(
              onPressed: _isScanning ? null : _startScanning,
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(_isScanning ? 'Сканирование...' : 'Отсканировать QR-код'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 16),

            // Разделитель
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'или',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 16),

            // Поле ввода билета вручную
            TextField(
              controller: _ticketController,
              decoration: const InputDecoration(
                labelText: 'Билет подключения',
                hintText: 'Вставьте билет вручную',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.ticket),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            // Поле ввода имени
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Имя участника',
                hintText: 'Например: Вова Младший',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 24),

            // Кнопка добавления
            ElevatedButton(
              onPressed: _nameController.text.isEmpty || 
                       (_ticketController.text.isEmpty && !_isScanning)
                  ? null
                  : _addMember,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Добавить в семью'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Запускает сканирование QR-кода
  Future<void> _startScanning() async {
    setState(() => _isScanning = true);

    try {
      // В реальной реализации здесь будет mobile_scanner
      // Симуляция сканирования
      await Future.delayed(const Duration(seconds: 2));
      
      // Симуляция полученного билета
      final scannedTicket = 'iroh-ticket-simulated-${DateTime.now().millisecondsSinceEpoch}';
      
      if (mounted) {
        _ticketController.text = scannedTicket;
        setState(() => _isScanning = false);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('QR-код успешно отсканирован')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isScanning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка сканирования: $e')),
        );
      }
    }
  }

  /// Добавляет участника семьи
  Future<void> _addMember() async {
    final name = _nameController.text.trim();
    final ticket = _ticketController.text.trim();

    if (name.isEmpty || ticket.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните все поля')),
      );
      return;
    }

    try {
      final p2pService = context.read<P2PService>();
      
      // Показываем индикатор загрузки
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Подключение к участнику...'),
            ],
          ),
        ),
      );

      await p2pService.addFamilyMember(ticket, name);

      if (mounted) {
        Navigator.pop(context); // Закрываем индикатор
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$name добавлен в семью')),
        );
        
        Navigator.pop(context); // Возвращаемся на главный экран
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Закрываем индикатор
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка добавления: $e')),
        );
      }
    }
  }
}
