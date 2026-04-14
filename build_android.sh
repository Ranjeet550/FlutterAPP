#!/bin/bash

# ERP Tracker - Android Build Script

echo ""
echo "========================================"
echo "ERP Tracker - Android Build"
echo "========================================"
echo ""

# Check if Flutter is installed
if ! command -v flutter &> /dev/null; then
    echo "Error: Flutter is not installed or not in PATH"
    exit 1
fi

echo "[1/4] Cleaning previous builds..."
flutter clean

echo ""
echo "[2/4] Getting dependencies..."
flutter pub get

echo ""
echo "[3/4] Building APK..."
echo ""
echo "Choose build type:"
echo "1. Debug APK (for testing)"
echo "2. Release APK (for production)"
echo ""
read -p "Enter your choice (1 or 2): " choice

case $choice in
    1)
        echo "Building Debug APK..."
        flutter build apk --debug
        echo ""
        echo "Debug APK built successfully!"
        echo "Location: build/app/outputs/flutter-apk/app-debug.apk"
        ;;
    2)
        echo "Building Release APK..."
        flutter build apk --release
        echo ""
        echo "Release APK built successfully!"
        echo "Location: build/app/outputs/flutter-apk/app-release.apk"
        ;;
    *)
        echo "Invalid choice!"
        exit 1
        ;;
esac

echo ""
echo "[4/4] Build complete!"
echo ""
