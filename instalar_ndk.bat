@echo off
cd /d "%~dp0"
set "SDK=%LOCALAPPDATA%\Android\Sdk"
set "SDKM=%SDK%\cmdline-tools\latest\bin\sdkmanager.bat"
set "NDK=28.2.13676358"

if not exist pubspec.yaml (
  echo Coloque este arquivo na pasta placar_esportivo, ao lado do pubspec.yaml.
  pause
  exit /b 1
)

if not exist "%SDKM%" (
  echo sdkmanager nao encontrado em: %SDKM%
  echo Instale o NDK pelo Android Studio: Settings, Android SDK, SDK Tools, NDK Side by side, versao %NDK%.
  pause
  exit /b 1
)

echo [1/3] Aceitando licencas do Android - responda y quando perguntar...
call flutter doctor --android-licenses

echo [2/3] Instalando o NDK %NDK%...
call "%SDKM%" --sdk_root="%SDK%" --install "ndk;%NDK%"

if not exist "%SDK%\ndk\%NDK%\source.properties" (
  echo.
  echo O NDK nao foi instalado. Instale pelo Android Studio: Settings, Android SDK, SDK Tools,
  echo marque Show Package Details, NDK Side by side, versao %NDK%, Apply.
  pause
  exit /b 1
)

echo [3/3] Gerando o APK...
call flutter build apk --release

echo.
echo APK em: build\app\outputs\flutter-apk\app-release.apk
pause
