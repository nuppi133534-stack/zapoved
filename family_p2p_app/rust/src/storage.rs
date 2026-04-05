//! Заглушки для модулей хранилища, криптографии и моделей
//! Эти файлы нужны для компиляции проекта

/// Модуль локального хранилища на базе SQLite (Drift)
pub mod storage {
    use anyhow::Result;

    /// Инициализация базы данных
    pub async fn init_database(data_dir: &str) -> Result<()> {
        log::info!("Инициализация БД в директории: {}", data_dir);
        Ok(())
    }

    /// Сохранение участника семьи в БД
    pub async fn save_family_member(peer_id: &str, name: &str) -> Result<()> {
        log::info!("Сохранение участника: {} ({})", name, peer_id);
        Ok(())
    }

    /// Получение всех участников из БД
    pub async fn get_all_family_members() -> Result<Vec<(String, String)>> {
        Ok(vec![])
    }

    /// Сохранение записи о файле в историю
    pub async fn save_file_record(record: &crate::FileRecord) -> Result<()> {
        log::info!("Сохранение записи о файле: {}", record.filename);
        Ok(())
    }
}

/// Модуль криптографических операций
pub mod crypto {
    use ed25519_dalek::{SigningKey, VerifyingKey, Signature};
    use anyhow::Result;

    /// Подписывает данные секретным ключом
    pub fn sign_data(secret_key: &SigningKey, data: &[u8]) -> Signature {
        secret_key.sign(data)
    }

    /// Проверяет подпись данным публичным ключом
    pub fn verify_signature(public_key: &VerifyingKey, data: &[u8], signature: &Signature) -> bool {
        public_key.verify_strict(data, signature).is_ok()
    }

    /// Вычисляет BLAKE3 хеш данных для проверки целостности
    pub fn compute_blake3_hash(data: &[u8]) -> String {
        let hash = blake3::hash(data);
        hash.to_hex().to_string()
    }

    /// Шифрует данные используя Noise Protocol
    pub fn encrypt_with_noise(data: &[u8], _peer_public_key: &VerifyingKey) -> Result<Vec<u8>> {
        // В реальной реализации здесь будет шифрование через Noise Protocol
        // для безопасного транспортного уровня
        Ok(data.to_vec())
    }

    /// Расшифровывает данные
    pub fn decrypt_with_noise(data: &[u8], _secret_key: &SigningKey) -> Result<Vec<u8>> {
        Ok(data.to_vec())
    }
}

/// Модуль моделей данных
pub mod models {
    use serde::{Deserialize, Serialize};

    /// Сообщение чата между участниками семьи
    #[derive(Debug, Clone, Serialize, Deserialize)]
    pub struct ChatMessage {
        pub id: String,
        pub sender_peer_id: String,
        pub content: String,
        pub timestamp: u64,
        pub message_type: MessageType,
    }

    /// Типы сообщений чата
    #[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
    pub enum MessageType {
        Text,
        Image,
        Video,
        System,
    }

    /// Настройки приложения
    #[derive(Debug, Clone, Serialize, Deserialize)]
    pub struct AppSettings {
        pub username: String,
        pub avatar_path: Option<String>,
        pub notifications_enabled: bool,
        pub auto_download_wifi_only: bool,
        pub max_upload_bandwidth_mbps: u32,
    }

    impl Default for AppSettings {
        fn default() -> Self {
            Self {
                username: "Unknown".to_string(),
                avatar_path: None,
                notifications_enabled: true,
                auto_download_wifi_only: false,
                max_upload_bandwidth_mbps: 10,
            }
        }
    }
}
