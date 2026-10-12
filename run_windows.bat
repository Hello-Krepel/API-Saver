@echo off
cd /d "%~dp0"
taskkill /F /IM api_key_manager.exe >nul 2>&1
echo Launching D's API Saver...
start "" "%~dp0build\windows\x64\runner\Debug\api_key_manager.exe"
