@echo off
rem Katran - cift tikla, oyun acilir.
rem Goruntu yavas ya da bozuksa: KATRAN-OYNA.bat uyumlu
rem Godot yolu: GODOT ortam degiskeni, yoksa Indirilenler klasorundeki surum.
if not defined GODOT set "GODOT=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (
	echo Godot bulunamadi: %GODOT%
	echo GODOT ortam degiskenini Godot exe yoluna ayarla.
	pause
	exit /b 1
)
if /i "%~1"=="uyumlu" (
	start "" "%GODOT%" --path "%~dp0." --rendering-method gl_compatibility
) else (
	start "" "%GODOT%" --path "%~dp0."
)
