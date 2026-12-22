@echo off
chcp 65001 >nul
setlocal

echo ========================================
echo       GAMING DIGEST - DEMO RESET
echo ========================================
echo.

set "PROJECT_DIR=%~dp0"
set "DB_HOST=dpg-dcdfgcon74is738vufeg-a.oregon-postgres.render.com"
set "DB_USER=gamingdigestdb_d1zg_user"
set "DB_NAME=gaming_digest_db"

echo Resetting demo data in Render PostgreSQL...
echo.

docker run --rm -it ^
  -e PGSSLMODE=require ^
  -v "%PROJECT_DIR%:/work" ^
  postgres:18 ^
  psql -h %DB_HOST% -p 5432 -U %DB_USER% -d %DB_NAME% ^
  -v ON_ERROR_STOP=1 ^
  -f /work/database/migrations/006_demo_reset.sql -W

if errorlevel 1 (
    echo.
    echo ERROR: Demo reset failed.
    pause
    exit /b 1
)

echo.
echo Demo data successfully reset!
echo.
pause