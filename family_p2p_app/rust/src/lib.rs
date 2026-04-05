//! Ядро P2P-сети для семейного приложения
//! Использует Iroh для децентрализованной связи с NAT traversal
//! и CRDT для синхронизации состояния между участниками семьи

use anyhow::{Context, Result};
use ed25519_dalek::{SigningKey, Signature, VerifyingKey};
use rand_core::OsRng;
use serde::{Deserialize, Serialize};
use std::sync::Arc;
use tokio::sync::{broadcast, RwLock};
use flutter_rust_bridge::frb;

// Модули для организации кода
mod network;
mod storage;
mod crypto;
mod models;

pub use network::*;
pub use storage::*;
pub use crypto::*;
pub use models::*;

/// Конфигурация узла сети
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NodeConfig {
    /// Имя пользователя в семье (Вова Младший, Катя, и т.д.)
    pub username: String,
    /// Путь к хранилищу данных
    pub data_dir: String,
    /// Порт для UDP соединений (для NAT traversal)
    pub udp_port: u16,
    /// Включить логирование
    pub enable_logging: bool,
}

impl Default for NodeConfig {
    fn default() -> Self {
        Self {
            username: "Unknown".to_string(),
            data_dir: "./data".to_string(),
            udp_port: 0, // 0 = автоматический выбор порта
            enable_logging: true,
        }
    }
}

/// Основной класс узла P2P сети
/// Управляет подключением к сети Iroh, передачей файлов и синхронизацией
pub struct P2PNode {
    /// Конфигурация узла
    config: NodeConfig,
    /// Секретный ключ для идентификации (Ed25519)
    secret_key: SigningKey,
    /// Публичный ключ (PeerID)
    public_key: VerifyingKey,
    /// Менеджер сетевых подключений Iroh
    network_manager: Option<Arc<RwLock<NetworkManager>>>,
    /// Канал для передачи событий загрузки файлов
    file_progress_sender: broadcast::Sender<FileProgressEvent>,
    /// Канал для входящих сообщений
    message_receiver: broadcast::Receiver<MessageEvent>,
}

/// Событие прогресса загрузки файла
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FileProgressEvent {
    /// Уникальный идентификатор файла
    pub file_id: String,
    /// PeerID отправителя
    pub sender_peer_id: String,
    /// Имя файла
    pub filename: String,
    /// Размер файла в байтах
    pub total_size: u64,
    /// Загружено байт на текущий момент
    pub downloaded_bytes: u64,
    /// Статус загрузки
    pub status: FileTransferStatus,
}

/// Статус передачи файла
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub enum FileTransferStatus {
    /// Ожидание начала загрузки
    Pending,
    /// Файл загружается
    Downloading,
    /// Загрузка завершена успешно
    Completed,
    /// Произошла ошибка при загрузке
    Error(String),
    /// Загрузка приостановлена
    Paused,
}

/// Событие сообщения
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MessageEvent {
    /// PeerID отправителя
    pub sender_peer_id: String,
    /// Тип сообщения
    pub message_type: MessageType,
    /// Содержимое сообщения
    pub payload: Vec<u8>,
    /// Временная метка
    pub timestamp: u64,
}

/// Типы сообщений в сети
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub enum MessageType {
    /// Текстовое сообщение
    Text,
    /// Метаданные файла (перед началом передачи)
    FileMetadata,
    /// Чанк файла (фрагмент по 1МБ)
    FileChunk,
    /// Подтверждение получения чанка
    ChunkAck,
    /// Запрос на повторную отправку чанка
    ChunkRetry,
}

impl P2PNode {
    /// Создает новый узел с генерацией ключей Ed25519
    #[frb(sync)]
    pub fn new(config: NodeConfig) -> Result<Self> {
        // Генерируем пару ключей Ed25519 для децентрализованной идентификации
        let secret_key = SigningKey::generate(&mut OsRng);
        let public_key = secret_key.verifying_key();

        // Создаем каналы для событий
        let (file_progress_sender, _) = broadcast::channel(100);
        let (message_sender, message_receiver) = broadcast::channel(100);

        log::info!("Создан новый узел с PeerID: {}", hex::encode(public_key.as_bytes()));

        Ok(Self {
            config,
            secret_key,
            public_key,
            network_manager: None,
            file_progress_sender,
            message_receiver,
        })
    }

    /// Возвращает публичный ключ (PeerID) в формате hex
    #[frb(sync)]
    pub fn get_peer_id(&self) -> String {
        hex::encode(self.public_key.as_bytes())
    }

    /// Возвращает имя пользователя
    #[frb(sync)]
    pub fn get_username(&self) -> String {
        self.config.username.clone()
    }

    /// Инициализирует сетевой стек Iroh
    /// Настраивает NAT traversal через UDP Hole Punching и DERP реле
    #[frb(async)]
    pub async fn initialize_network(&mut self) -> Result<String> {
        log::info!("Инициализация сетевого стека Iroh...");

        // Создаем менеджер сети с использованием Iroh Endpoint
        let mut network_manager = NetworkManager::new(
            self.secret_key.clone(),
            self.config.udp_port,
        ).await?;

        // Запускаем прослушивание входящих подключений
        network_manager.start_listening().await?;

        // Сохраняем менеджер сети
        self.network_manager = Some(Arc::new(RwLock::new(network_manager)));

        log::info!("Сеть Iroh успешно инициализирована");
        
        Ok(self.get_peer_id())
    }

    /// Генерирует билет подключения для добавления в семью
    /// Билет содержит информацию о том, как подключиться к этому узлу
    #[frb(async)]
    pub async fn generate_connection_ticket(&self) -> Result<String> {
        if let Some(ref manager) = self.network_manager {
            let ticket = manager.read().await.generate_endpoint_ticket().await?;
            Ok(ticket)
        } else {
            anyhow::bail!("Сеть не инициализирована. Вызовите initialize_network()")
        }
    }

    /// Подключается к другому узлу по билету
    #[frb(async)]
    pub async fn connect_to_peer(&self, ticket: String) -> Result<()> {
        if let Some(ref manager) = self.network_manager {
            manager.read().await.connect_from_ticket(ticket).await?;
            Ok(())
        } else {
            anyhow::bail!("Сеть не инициализирована")
        }
    }

    /// Отправляет файл другому участнику семьи
    /// Файл разбивается на чанки по 1МБ с проверкой целостности BLAKE3
    #[frb(async)]
    pub async fn send_file(&self, peer_id: String, file_path: String, filename: String) -> Result<String> {
        if let Some(ref manager) = self.network_manager {
            let file_id = uuid::Uuid::new_v4().to_string();
            
            // Запускаем передачу файла в фоне
            let progress_sender = self.file_progress_sender.clone();
            let manager_clone = manager.clone();
            
            tokio::spawn(async move {
                if let Err(e) = manager_clone.read().await.send_file_with_chunks(
                    &peer_id,
                    &file_path,
                    &filename,
                    &file_id,
                    progress_sender,
                ).await {
                    log::error!("Ошибка при отправке файла {}: {}", file_id, e);
                }
            });

            Ok(file_id)
        } else {
            anyhow::bail!("Сеть не инициализирована")
        }
    }

    /// Подписывается на события прогресса загрузки файлов
    /// Возвращает поток событий для отображения прогресс-бара
    #[frb(stream)]
    pub async fn subscribe_file_progress(&self) -> broadcast::Receiver<FileProgressEvent> {
        self.file_progress_sender.subscribe()
    }

    /// Добавляет контакт в локальную базу данных
    /// Сопоставляет PeerID с именем пользователя
    #[frb(async)]
    pub async fn add_family_member(&self, peer_id: String, name: String, invitation_ticket: String) -> Result<()> {
        // Здесь будет логика добавления в локальную БД
        // Для демонстрации просто логируем
        log::info!("Добавлен участник семьи: {} (PeerID: {})", name, peer_id);
        
        // Пытаемся подключиться к новому участнику
        if let Some(ref manager) = self.network_manager {
            manager.read().await.connect_from_ticket(invitation_ticket).await?;
        }
        
        Ok(())
    }

    /// Получает список всех участников семьи из локальной БД
    #[frb(sync)]
    pub fn get_family_members(&self) -> Vec<FamilyMember> {
        // Заглушка - в реальной реализации будет запрос к SQLite
        vec![
            FamilyMember {
                peer_id: "peer_1".to_string(),
                name: "Вова Младший".to_string(),
                is_online: true,
                last_seen: 0,
            },
            FamilyMember {
                peer_id: "peer_2".to_string(),
                name: "Катя".to_string(),
                is_online: false,
                last_seen: 1704067200,
            },
            FamilyMember {
                peer_id: "peer_3".to_string(),
                name: "Вова Старший".to_string(),
                is_online: true,
                last_seen: 0,
            },
            FamilyMember {
                peer_id: "peer_4".to_string(),
                name: "Миша".to_string(),
                is_online: false,
                last_seen: 1704063600,
            },
        ]
    }

    /// Получает историю переданных файлов из локальной БД
    #[frb(sync)]
    pub fn get_file_history(&self) -> Vec<FileRecord> {
        // Заглушка - в реальной реализации будет запрос к SQLite
        vec![]
    }
}

/// Участник семьи
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FamilyMember {
    /// PeerID участника
    pub peer_id: String,
    /// Отображаемое имя
    pub name: String,
    /// Онлайн ли участник сейчас
    pub is_online: bool,
    /// Время последней активности (Unix timestamp)
    pub last_seen: u64,
}

/// Запись о файле в истории
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FileRecord {
    /// Уникальный идентификатор записи
    pub id: String,
    /// PeerID отправителя или получателя
    pub peer_id: String,
    /// Имя файла
    pub filename: String,
    /// Размер файла в байтах
    pub size: u64,
    /// Это входящий или исходящий файл
    pub is_incoming: bool,
    /// Статус передачи
    pub status: FileTransferStatus,
    /// Хеш BLAKE3 для проверки целостности
    pub blake3_hash: String,
    /// Временная метка
    pub timestamp: u64,
    /// Путь к локальному файлу
    pub local_path: Option<String>,
}
