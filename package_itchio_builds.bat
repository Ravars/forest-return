@echo off
setlocal EnableDelayedExpansion

REM ============================================================================
REM Forest Return - Package all exported builds for itch.io
REM Outputs clean, ready-to-upload packages into builds\itchio\
REM   - forest-return-web.zip      (index.html at root for itch.io HTML5)
REM   - forest-return-windows.zip
REM   - forest-return-linux.zip
REM   - forest-return-android.zip  (+ forest-return-android.apk direct copy)
REM ============================================================================

set "ROOT_DIR=%~dp0"
set "BUILDS_DIR=%ROOT_DIR%builds"
set "OUT_DIR=%BUILDS_DIR%\itchio"

if not exist "%BUILDS_DIR%" (
    echo [ERROR] Builds folder not found: "%BUILDS_DIR%"
    exit /b 1
)

if not exist "%OUT_DIR%" mkdir "%OUT_DIR%"

echo.
echo === Packaging Forest Return builds for itch.io ===
echo Output folder: "%OUT_DIR%"
echo.

call :zip_platform "web"     "forest-return-web.zip"
call :zip_platform "windows" "forest-return-windows.zip"
call :zip_platform "linux"   "forest-return-linux.zip"
call :pack_android

echo.
echo === Done! Ready for itch.io upload: ===
dir /b "%OUT_DIR%"
echo.

REM Pause only if launched interactively without --no-pause
if /I not "%~1"=="--no-pause" (
    echo Press any key to close...
    pause >nul
)
exit /b 0


:zip_platform
set "PLAT=%~1"
set "ZIP_NAME=%~2"
set "SRC_DIR=%BUILDS_DIR%\%PLAT%"
set "DEST_ZIP=%OUT_DIR%\%ZIP_NAME%"

if not exist "%SRC_DIR%" (
    echo [SKIP] %PLAT% folder not found: "%SRC_DIR%"
    goto :eof
)

if exist "%DEST_ZIP%" del /f /q "%DEST_ZIP%"

echo [ZIP] %PLAT% -^> %ZIP_NAME%
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$src = '%SRC_DIR%'; $dst = '%DEST_ZIP%'; " ^
  "$files = Get-ChildItem -LiteralPath $src -File | Where-Object { $_.Extension -notin '.zip', '.idsig' }; " ^
  "if ($files.Count -eq 0) { Write-Host '  [WARN] No build files found in' $src; exit 0 }; " ^
  "Compress-Archive -LiteralPath $files.FullName -DestinationPath $dst -Force; " ^
  "$mb = [Math]::Round((Get-Item $dst).Length / 1MB, 2); " ^
  "Write-Host ('  OK: ' + (Split-Path $dst -Leaf) + ' (' + $mb + ' MB, ' + $files.Count + ' files)')"
goto :eof


:pack_android
set "SRC_DIR=%BUILDS_DIR%\android"
set "APK_SRC=%SRC_DIR%\ForestReturn.apk"
set "APK_DST=%OUT_DIR%\forest-return-android.apk"
set "ZIP_DST=%OUT_DIR%\forest-return-android.zip"

if not exist "%APK_SRC%" (
    echo [SKIP] Android APK not found: "%APK_SRC%"
    goto :eof
)

if exist "%APK_DST%" del /f /q "%APK_DST%"
if exist "%ZIP_DST%" del /f /q "%ZIP_DST%"

echo [APK] android -^> forest-return-android.apk + forest-return-android.zip
copy /y "%APK_SRC%" "%APK_DST%" >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "Compress-Archive -LiteralPath '%APK_SRC%' -DestinationPath '%ZIP_DST%' -Force; " ^
  "$mb = [Math]::Round((Get-Item '%ZIP_DST%').Length / 1MB, 2); " ^
  "Write-Host ('  OK: forest-return-android.zip (' + $mb + ' MB) + forest-return-android.apk')"
goto :eof
