@echo off
setlocal
rem Builds build\RetinaCode.exe. Use "build.bat release" for build\release\RetinaCode.exe.
rem Add "run" to open Retina Code after a successful build.

set "OUT=build"
set "DEFINES="
set "RUN_AFTER_BUILD="
:arguments
if "%~1"=="" goto :configure
if /i "%~1"=="release" (
    set "OUT=build\release"
    set "DEFINES=/DRELEASE_BUILD"
) else if /i "%~1"=="run" (
    set "RUN_AFTER_BUILD=1"
) else (
    echo Usage: build.bat [release] [run] >&2
    exit /b 1
)
shift
goto :arguments

:configure
if not defined QT (
    if exist "C:\Qt\6.12.1\msvc2022_64\include\QtCore" (
        set "QT=C:\Qt\6.12.1\msvc2022_64"
    ) else (
        set "QT=C:\Qt\6.10.2\msvc2022_64"
    )
)
if not exist "%QT%\lib\Qt6Widgets.lib" (
    echo Qt 6 for MSVC was not found at "%QT%". Set QT to the installed msvc2022_64 folder. >&2
    exit /b 1
)

where cl >nul 2>nul
if errorlevel 1 (
    if not defined VCVARS if exist "%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" (
        for /f "usebackq delims=" %%V in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VCVARS=%%V\VC\Auxiliary\Build\vcvars64.bat"
    )
    if not defined VCVARS (
        echo MSVC was not found. Install the Visual Studio C++ build tools or set VCVARS to vcvars64.bat. >&2
        exit /b 1
    )
    goto :load_msvc
)
goto :build

:load_msvc
call "%VCVARS%" >nul || exit /b 1

:build

pushd "%~dp0" || exit /b 1
if not exist "%OUT%\platforms" mkdir "%OUT%\platforms" || goto :failed
if not exist "%OUT%\imageformats" mkdir "%OUT%\imageformats" || goto :failed

rem Copy the Qt runtime beside the executable for either build configuration.
for %%L in (Core Gui Widgets) do (
    if not exist "%OUT%\Qt6%%L.dll" copy /y "%QT%\bin\Qt6%%L.dll" "%OUT%" >nul || goto :failed
)
if not exist "%OUT%\platforms\qwindows.dll" copy /y "%QT%\plugins\platforms\qwindows.dll" "%OUT%\platforms" >nul || goto :failed
rem The optional image plugins depend on which Qt modules were installed.
if exist "%QT%\bin\Qt6Svg.dll" if not exist "%OUT%\Qt6Svg.dll" copy /y "%QT%\bin\Qt6Svg.dll" "%OUT%" >nul || goto :failed
for %%P in (qjpeg qgif qsvg) do (
    if exist "%QT%\plugins\imageformats\%%P.dll" if not exist "%OUT%\imageformats\%%P.dll" copy /y "%QT%\plugins\imageformats\%%P.dll" "%OUT%\imageformats" >nul || goto :failed
)

set "QT_VER="
for /d %%V in ("%QT%\include\QtCore\6.*") do set "QT_VER=%%~nxV"
if not defined QT_VER (
    echo Qt's versioned headers were not found under "%QT%\include\QtCore". >&2
    goto :failed
)

echo Compiling and linking Retina Code. This can take a minute.
echo Build log: "%CD%\%OUT%\build.log"
rc /nologo /fo "%OUT%\retina-code.res" resources\retina-code.rc > "%OUT%\build.log" 2>&1
if errorlevel 1 goto :compile_failed
rem The editor builds as one translation unit and uses Qt's versioned private headers.
cl /nologo /O2 /std:c++20 /utf-8 /permissive- /Zc:__cplusplus /MD /EHs-c- /D_HAS_EXCEPTIONS=0 ^
   /DNDEBUG /DQT_NO_DEBUG /DUNICODE /D_UNICODE ^
   /I "%QT%\include" /I "%QT%\include\QtCore" /I "%QT%\include\QtGui" /I "%QT%\include\QtWidgets" ^
   /I "%QT%\include\QtCore\%QT_VER%" /I "%QT%\include\QtCore\%QT_VER%\QtCore" ^
   /I "%QT%\include\QtGui\%QT_VER%" /I "%QT%\include\QtGui\%QT_VER%\QtGui" ^
   %DEFINES% source\main_qt.cpp "%OUT%\retina-code.res" /Fo"%OUT%\main_qt.obj" /Fe"%OUT%\RetinaCode.exe" ^
   /link /SUBSYSTEM:WINDOWS /ENTRY:mainCRTStartup /INCREMENTAL:NO /MANIFEST:NO ^
   /LIBPATH:"%QT%\lib" Qt6Core.lib Qt6Gui.lib Qt6Widgets.lib user32.lib winhttp.lib delayimp.lib /DELAYLOAD:winhttp.dll ^
   >> "%OUT%\build.log" 2>&1
if errorlevel 1 goto :compile_failed

echo Built "%CD%\%OUT%\RetinaCode.exe".
if defined RUN_AFTER_BUILD start "" "%CD%\%OUT%\RetinaCode.exe"
popd
endlocal & set "QT=%QT%" & set "VCVARS=%VCVARS%" & exit /b 0

:compile_failed
type "%OUT%\build.log"
:failed
echo Retina Code build failed. >&2
popd
exit /b 1
