# Hospital HR - Stage E: install (first time only) and start the application.
# Usage (from the "step 5" folder):
#   powershell -ExecutionPolicy Bypass -File run_app.ps1
# Optional: -DbPort 5433 -DbName hospital_hr -DbUser hr_admin -DbHost localhost -AppPort 5000
param(
    [string]$DbHost = "localhost",
    [string]$DbPort = "5432",
    [string]$DbName = "hospital_hr",
    [string]$DbUser = "hr_admin",
    [string]$AppPort = "5000"
)
$ErrorActionPreference = "Stop"
$app = Join-Path $PSScriptRoot "app"
$venv = Join-Path $app ".venv"
$python = Join-Path $venv "Scripts\python.exe"

if (-not (Test-Path $python)) {
    Write-Host "Creating a virtual environment and installing the packages (first run only)..."
    python -m venv $venv
    & $python -m pip install --quiet --upgrade pip
    & $python -m pip install --quiet -r (Join-Path $app "requirements.txt")
}

# default values shown on the login screen (the password is typed there)
$env:HR_DB_HOST = $DbHost
$env:HR_DB_PORT = $DbPort
$env:HR_DB_NAME = $DbName
$env:HR_DB_USER = $DbUser
$env:HR_GUI_PORT = $AppPort

Set-Location $app
& $python app.py
