@echo off
cd /d "%~dp0"

if not exist pubspec.yaml (
  echo Coloque este arquivo DENTRO da pasta placar_esportivo, ao lado do pubspec.yaml.
  pause
  exit /b 1
)

echo [1/4] Gerando a pasta android...
call flutter create . --platforms=android
if errorlevel 1 (
  echo Erro no flutter create. Verifique se ha espaco em disco e se o Flutter esta no PATH.
  pause
  exit /b 1
)

echo [2/4] Removendo teste padrao (se existir)...
if exist test\widget_test.dart del test\widget_test.dart

echo [3/4] Ajustando AndroidManifest.xml...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0configurar_android.ps1"
if errorlevel 1 (
  pause
  exit /b 1
)

echo [4/4] Baixando dependencias...
call flutter pub get

echo.
echo Pronto! Abra a pasta no Android Studio, escolha o emulador e rode lib\main.dart.
pause
