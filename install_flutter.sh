#!/bin/bash
# StereoDiet Automated Flutter SDK Installer for Apple Silicon macOS (arm64)
set -e

echo "================================================================="
echo "   StereoDiet: Automated Flutter SDK Installer (macOS arm64)     "
echo "================================================================="

# 1. Create a custom development directory
DEV_DIR="$HOME/development"
echo "Creating development folder at $DEV_DIR..."
mkdir -p "$DEV_DIR"
cd "$DEV_DIR"

# 2. Download stable Flutter SDK for Apple Silicon
FLUTTER_ZIP="flutter_macos_arm64_3.22.2-stable.zip"
FLUTTER_URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/$FLUTTER_ZIP"

if [ ! -d "flutter" ]; then
  echo "Downloading stable Flutter SDK for Apple Silicon..."
  curl -L -O "$FLUTTER_URL"
  
  echo "Extracting Flutter SDK archive (this may take a minute)..."
  unzip -q "$FLUTTER_ZIP"
  
  echo "Cleaning up download archive..."
  rm "$FLUTTER_ZIP"
  echo "Flutter SDK extracted successfully to $DEV_DIR/flutter"
else
  echo "Flutter SDK directory already exists at $DEV_DIR/flutter"
fi

# 3. Configure local PATH settings in .zprofile
ZPROFILE="$HOME/.zprofile"
EXPORT_LINE='export PATH="$HOME/development/flutter/bin:$PATH"'

echo "Configuring PATH environment variables..."
if [ -f "$ZPROFILE" ]; then
  if ! grep -q "development/flutter/bin" "$ZPROFILE"; then
    echo "" >> "$ZPROFILE"
    echo "# Flutter SDK Configuration" >> "$ZPROFILE"
    echo "$EXPORT_LINE" >> "$ZPROFILE"
    echo "Successfully appended Flutter path configuration to $ZPROFILE"
  else
    echo "Flutter path is already configured in $ZPROFILE"
  fi
else
  # Create profile if not present
  echo "# Flutter SDK Configuration" > "$ZPROFILE"
  echo "$EXPORT_LINE" >> "$ZPROFILE"
  echo "Created $ZPROFILE and appended Flutter path configuration."
fi

echo "================================================================="
echo "               INSTALLATION COMPLETE SUCCESSFULLY                "
echo "================================================================="
echo "To activate the environment in your current terminal session, run:"
echo "  source ~/.zprofile"
echo ""
echo "Then, execute your command again:"
echo "  flutter pub get"
echo "================================================================="
