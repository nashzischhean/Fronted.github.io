@echo off
setlocal
cd /d "%~dp0"
set "JOB_CONNECT_JDK="
for /d %%D in ("%LOCALAPPDATA%\JobConnect\jdk21\*") do if exist "%%~fD\bin\java.exe" set "JOB_CONNECT_JDK=%%~fD"
if not defined JOB_CONNECT_JDK (
    echo Java 21 was not found in %LOCALAPPDATA%\JobConnect\jdk21.
    echo Install a JDK 21 there or configure Flutter to use a compatible JDK.
    exit /b 1
)
set "GRADLE_OPTS=%GRADLE_OPTS% -Dorg.gradle.java.home="%JOB_CONNECT_JDK%""
call flutter build apk --debug
exit /b %ERRORLEVEL%
