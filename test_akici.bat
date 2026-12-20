@echo off
rem Katran - akici test baslaticisi.
rem Ekran surucusu eksik/sorunluyken Vulkan cok yavaslayabilir. Bu mod OpenGL + 960x540 ile calisir.
rem Normal (Vulkan) calistirmak icin: test_akici.bat normal
rem Godot yolu: GODOT ortam degiskeni, yoksa Indirilenler klasorundeki 4.8 konsol surumu.
if not defined GODOT set "GODOT=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"
if not exist "%GODOT%" (
	echo Godot bulunamadi: %GODOT%
	echo GODOT ortam degiskenini Godot exe yoluna ayarla.
	exit /b 1
)
cd /d "%~dp0"
if /i "%1"=="normal" (
	"%GODOT%" --path . --print-fps
) else (
	"%GODOT%" --path . --rendering-method gl_compatibility --resolution 960x540 --print-fps
)
