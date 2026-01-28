# Script para inicializar repositorio Git y subirlo a GitHub
# Ejecutar: .\init_github.ps1

Write-Host "🚀 Battery Guardian - Inicializador de GitHub" -ForegroundColor Cyan
Write-Host "============================================`n" -ForegroundColor Cyan

# Verificar que git esté instalado
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "❌ Git no está instalado. Descárgalo de: https://git-scm.com/" -ForegroundColor Red
    exit 1
}

Write-Host "📦 Paso 1: Inicializando repositorio Git..." -ForegroundColor Yellow
git init
git branch -M main

Write-Host "`n📝 Paso 2: Agregando archivos al staging..." -ForegroundColor Yellow
git add .

Write-Host "`n💾 Paso 3: Creando commit inicial..." -ForegroundColor Yellow
git commit -m "Initial commit: Battery Guardian v1.0.0

Features:
- Monitoreo inteligente de batería
- Alarma full-screen al 100%
- Sonidos personalizables
- Historial de cargas con exportación CSV
- Background service optimizado
- Dark mode profundo con diseño moderno"

Write-Host "`n✅ Repositorio local inicializado!" -ForegroundColor Green

Write-Host "`n" -ForegroundColor White
Write-Host "===================================================" -ForegroundColor Cyan
Write-Host "🌐 SIGUIENTE: Crear repositorio en GitHub" -ForegroundColor Cyan
Write-Host "===================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. Ve a: https://github.com/new" -ForegroundColor White
Write-Host "2. Nombre del repo: battery-guardian" -ForegroundColor White
Write-Host "3. Descripción: Monitor inteligente de batería para Android" -ForegroundColor White
Write-Host "4. Público o Privado (tú decides)" -ForegroundColor White
Write-Host "5. NO marques 'Initialize with README' ni nada más" -ForegroundColor White
Write-Host "6. Click en 'Create repository'" -ForegroundColor White
Write-Host ""
Write-Host "Después ejecuta estos comandos (reemplaza TU-USUARIO):" -ForegroundColor Yellow
Write-Host ""
Write-Host "  git remote add origin https://github.com/TU-USUARIO/battery-guardian.git" -ForegroundColor Cyan
Write-Host "  git push -u origin main" -ForegroundColor Cyan
Write-Host ""
Write-Host "¡Listo! 🎉 Tu proyecto estará en GitHub" -ForegroundColor Green
