@echo off
SETLOCAL EnableDelayedExpansion

TITLE SMER Launcher

echo ==========================================
echo      Starting SMER Shiny App...
echo ==========================================

REM 1. Method A: Check PATH
where Rscript >nul 2>&1
IF %ERRORLEVEL% EQU 0 (
    echo [INFO] Found Rscript in PATH.
    SET "RSCRIPT_PATH=Rscript"
    GOTO :LaunchApp
)

REM 2. Method B: Check Windows Registry (both 64- and 32-bit hive)
echo [INFO] Rscript not in PATH. Checking Registry...
SET "R_REG_PATH="
FOR /F "tokens=2*" %%A IN ('reg query "HKLM\SOFTWARE\R-core\R" /v InstallPath 2^>nul') DO (
    SET "R_REG_PATH=%%B"
)
IF NOT DEFINED R_REG_PATH (
  FOR /F "tokens=2*" %%A IN ('reg query "HKLM\SOFTWARE\WOW6432Node\R-core\R" /v InstallPath 2^>nul') DO (
    SET "R_REG_PATH=%%B"
  )
)

IF DEFINED R_REG_PATH (
    SET "RSCRIPT_PATH=!R_REG_PATH!\bin\Rscript.exe"
    echo [INFO] Found R via Registry at: !RSCRIPT_PATH!
    GOTO :LaunchApp
)

REM 3. Method C: Brute Force Search in Program Files
echo [INFO] Registry check failed. Searching Program Files...
SET "LATEST_R="
FOR /D %%D IN ("%ProgramFiles%\R\R-*") DO (
    SET "LATEST_R=%%~fD"
)
IF NOT DEFINED LATEST_R (
  FOR /D %%D IN ("%ProgramFiles(x86)%\R\R-*") DO (
    SET "LATEST_R=%%~fD"
  )
)

IF DEFINED LATEST_R (
    SET "RSCRIPT_PATH=%LATEST_R%\bin\Rscript.exe"
    echo [INFO] Found R in Program Files at: !RSCRIPT_PATH!
    GOTO :LaunchApp
)

REM 4. Failure
echo.
echo [ERROR] Could not find R installation!
echo.
echo Troubleshooting:
echo 1. Is R installed? (https://cloud.r-project.org/)
echo 2. If installed to a custom location, please edit this file 
echo    and set RSCRIPT_PATH manually.
echo.
pause
EXIT /B 1

:LaunchApp
echo [INFO] Launching app...
echo.

"%RSCRIPT_PATH%" -e "if (require('shiny', quietly=TRUE) == FALSE) install.packages('shiny', repos='https://cloud.r-project.org'); shiny::runApp('.', launch.browser=TRUE, host='127.0.0.1', port=3838)"

IF %ERRORLEVEL% NEQ 0 (
    echo.
    echo [ERROR] The application exited with an error.
    pause
)
ENDLOCAL
EXIT /B 0
