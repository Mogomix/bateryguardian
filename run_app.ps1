param([string]$Device)

# Script mínimo y estable para ejecutar Battery Guardian
# Uso: .\run_app.ps1 [-Device DEVICE_ID]

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location -Path $scriptDir

flutter pub get

if ($Device) {
  flutter run -d $Device
} else {
  flutter run
}
