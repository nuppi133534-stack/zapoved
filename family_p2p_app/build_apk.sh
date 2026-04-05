#!/bin/bash

# Скрипт автоматической сборки Family P2P App
# Использование: ./build_apk.sh [debug|release]

set -e

echo "🚀 Сборка Family P2P App"
echo "========================"

# Определение режима сборки
BUILD_MODE="${1:-debug}"

if [ "$BUILD_MODE" != "debug" ] && [ "$BUILD_MODE" != "release" ]; then
    echo "❌ Ошибка: режим должен быть 'debug' или 'release'"
    echo "Использование: $0 [debug|release]"
    exit 1
fi

echo "📋 Режим сборки: $BUILD_MODE"

# Проверка наличия инструментов
echo ""
echo "🔍 Проверка инструментов..."

if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter не найден. Установите Flutter SDK."
    exit 1
fi

if ! command -v cargo &> /dev/null; then
    echo "❌ Rust/Cargo не найден. Установите Rust."
    exit 1
fi

if ! command -v flutter_rust_bridge_codegen &> /dev/null; then
    echo "⚠️  flutter_rust_bridge_codegen не найден. Установка..."
    cargo install flutter_rust_bridge_codegen
fi

echo "✅ Все инструменты найдены"

# Переход в директорию проекта
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo ""
echo "📦 Установка зависимостей Flutter..."
flutter pub get

echo ""
echo "🔨 Генерация моста Flutter-Rust..."
flutter_rust_bridge_codegen generate

echo ""
echo "🏗️  Сборка APK ($BUILD_MODE)..."

if [ "$BUILD_MODE" = "debug" ]; then
    flutter build apk --debug
    APK_PATH="build/app/outputs/flutter-apk/app-debug.apk"
else
    flutter build apk --release
    APK_PATH="build/app/outputs/flutter-apk/app-release.apk"
fi

echo ""
echo "✅ Сборка завершена!"
echo "📱 APK файл: $APK_PATH"
echo ""
echo "📊 Размер файла:"
ls -lh "$APK_PATH"

echo ""
echo "🔗 Для установки на устройство выполните:"
echo "   adb install $APK_PATH"
echo ""
echo "или подключите устройство и выполните:"
echo "   flutter install"
