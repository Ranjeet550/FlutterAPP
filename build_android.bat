@echo off
REM ERP Tracker - Android Build Script

echo.
echo ========================================
echo ERP Tracker - Android Build
echo ========================================
echo.

REM Check if Flutter is installed
flutter --version >nul 2>&1
if errorlevel 1 (
    echo Error: Flutter is not installed or not in PATH
    pause
    exit /b 1
)

echo [1/4] Cleaning previous builds...
flutter clean

echo.
echo [2/4] Getting dependencies...
flutter pub get

echo.
echo [3/4] Building APK...
echo.
echo Choose build type:
echo 1. Debug APK (for testing)
echo 2. Release APK (for production)
echo.
set /p choice="Enter your choice (1 or 2): "

if "%choice%"=="1" (
    echo Building Debug APK...
    flutter build apk --debug
    echo.
    echo Debug APK built successfully!
    echo Location: build\app\outputs\flutter-apk\app-debug.apk
) else if "%choice%"=="2" (
    echo Building Release APK...
    flutter build apk --release
    echo.
    echo Release APK built successfully!
    echo Location: build\app\outputs\flutter-apk\app-release.apk
) else (
    echo Invalid choice!
    pause
    exit /b 1
)

echo.
echo [4/4] Build complete!
echo.
pause
