#!/bin/bash
# ============================================================
#  FORCOM EASY LABEL — Script de compilación automática
#  Ejecutar en Linux/macOS/WSL:  bash COMPILAR.sh
#  Resultado: build/app/outputs/flutter-apk/app-release.apk
# ============================================================
set -e

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║   FORCOM EASY LABEL — Compilador automático         ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""

# --- 1. Verificar Java ---
if ! command -v java &>/dev/null; then
    echo "❌ Java no encontrado. Instalando OpenJDK 17..."
    if command -v apt-get &>/dev/null; then
        sudo apt-get update -qq && sudo apt-get install -y -qq openjdk-17-jdk
    elif command -v brew &>/dev/null; then
        brew install openjdk@17
    else
        echo "Instalá Java 17 manualmente: https://adoptium.net"
        exit 1
    fi
fi
echo "✅ Java: $(java -version 2>&1 | head -1)"

# --- 2. Instalar Flutter si no existe ---
FLUTTER_DIR="$HOME/.flutter-sdk"
if [ ! -f "$FLUTTER_DIR/bin/flutter" ]; then
    echo "📥 Descargando Flutter SDK (puede tardar unos minutos)..."
    mkdir -p "$FLUTTER_DIR"

    OS=$(uname -s | tr '[:upper:]' '[:lower:]')
    ARCH=$(uname -m)

    if [ "$OS" = "darwin" ]; then
        if [ "$ARCH" = "arm64" ]; then
            URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/flutter_macos_arm64_3.24.0-stable.zip"
        else
            URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/flutter_macos_3.24.0-stable.zip"
        fi
        curl -sSL "$URL" -o /tmp/flutter.zip
        unzip -qo /tmp/flutter.zip -d "$HOME"
        mv "$HOME/flutter" "$FLUTTER_DIR"
        rm /tmp/flutter.zip
    else
        URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.24.0-stable.tar.xz"
        curl -sSL "$URL" | tar -xJ -C "$HOME"
        mv "$HOME/flutter" "$FLUTTER_DIR"
    fi
    echo "✅ Flutter instalado en $FLUTTER_DIR"
else
    echo "✅ Flutter ya instalado"
fi

export PATH="$FLUTTER_DIR/bin:$PATH"

# --- 3. Aceptar licencias automáticamente ---
echo "📋 Aceptando licencias Android..."
yes | flutter doctor --android-licenses 2>/dev/null || true

# --- 4. Descargar dependencias ---
echo "📦 Descargando dependencias del proyecto..."
flutter pub get

# --- 5. Compilar APK ---
echo ""
echo "🔨 Compilando APK... (esto puede tardar 2-5 minutos)"
echo ""
flutter build apk --debug --no-tree-shake-icons

APK_PATH="build/app/outputs/flutter-apk/app-debug.apk"

if [ -f "$APK_PATH" ]; then
    SIZE=$(du -h "$APK_PATH" | cut -f1)
    echo ""
    echo "╔══════════════════════════════════════════════════════╗"
    echo "║   ✅ ¡APK COMPILADO EXITOSAMENTE!                   ║"
    echo "╠══════════════════════════════════════════════════════╣"
    echo "║   Archivo: $APK_PATH"
    echo "║   Tamaño:  $SIZE"
    echo "║                                                      ║"
    echo "║   Próximo paso:                                      ║"
    echo "║   Subir el APK a forcom.tech/easylabel               ║"
    echo "╚══════════════════════════════════════════════════════╝"
    echo ""

    # Copiar a raíz del proyecto para fácil acceso
    cp "$APK_PATH" ./FORCOM_EasyLabel.apk
    echo "📱 Copia en: ./FORCOM_EasyLabel.apk"
else
    echo "❌ Error en la compilación. Revisá los mensajes arriba."
    exit 1
fi
