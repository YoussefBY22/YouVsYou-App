@echo off
rem You vs You - setup, PC launch, APK build + install on the USB phone
cd /d "%~dp0"
set ADB=adb
where adb >nul 2>nul || set ADB="%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe"
echo [1/4] Platform setup...
python scripts\setup_platforms.py || goto :err
echo [2/4] Building APK...
call flutter build apk --release || goto :err
echo [3/4] Installing on phone...
%ADB% install -r build\app\outputs\flutter-apk\app-release.apk || goto :err
echo [4/4] Launching desktop app...
call flutter run -d windows --release
goto :eof
:err
echo Something failed - read the error above, then fix it and run this file again.
pause
