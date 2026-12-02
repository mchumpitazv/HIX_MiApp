@echo off

if exist "%ProgramFiles%\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvarsall.bat" (
    call "%ProgramFiles%\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvarsall.bat" amd64
)

if exist app.exe del app.exe

if not exist "app.res" (
    rc -r app.rc
)

set hix=c:\HIX
set ut=c:\HIX_UT
set hbdir=c:\HIX_harbour\msvc64
set hbmsvc=%hbdir%

set include=%include%;%hbdir%\include;%hix%\src\include;%ut%\include
set lib=%lib%;%hbdir%\lib;%ut%\lib\tweb\msvc64
set path=%path%;c:\windows\system32;c:\windows;%hbmsvc%\bin;%hbdir%

rem ------------------------------------------------------------
rem Validacion de librerias y archivos HBX
rem ------------------------------------------------------------

if not exist "%hix%\hix_server.hbx" (
    echo *** ERROR: %hix%\hix_server.hbx not found.
    goto error
)
if not exist "%ut%\tweb.hbx" (
    echo *** ERROR: %ut%\tweb.hbx not found.
    goto error
)
if not exist "%hbdir%\include\harbour.hbx" (
    echo *** ERROR: %hbdir%\include\harbour.hbx not found.
    goto error
)
if not exist "%hix%\lib\msvc64\hix_server.lib" (
    echo *** ERROR: %hix%\lib\msvc64\hix_server.lib not found.
    goto error
)
if not exist "%ut%\lib\tweb\msvc64\tweb.lib" (
    echo *** ERROR: %ut%\lib\tweb\msvc64\tweb.lib not found.
    goto error
)

rem ------------------------------------------------------------

hbmk2 app.hbp -comp=msvc64
pause

if errorlevel 1 goto error

if exist app.exp del app.exp
if exist app.lib del app.lib
if exist app.res del app.res

@cls
app.exe

goto exit

:error
pause

:exit