# 🔋 Battery Guardian - Instrucciones de Alarma

## 🎵 Sonido de Alarma

La aplicación viene configurada por defecto para usar el **sonido de alarma del sistema**. Esto significa que funcionará inmediatamente sin necesidad de archivos adicionales.

### Opciones de Sonido Disponibles

La alarma puede usar:
1. **Sonido del sistema** (predeterminado) - Usa el sonido de alerta del dispositivo
2. **Sonidos incluidos** - Campana Suave, Alerta Beep, Campanada
3. **Sonido personalizado** - Cualquier archivo de audio que agregues desde la app

### Cambiar el Sonido de Alarma

1. Ve a **Configuración** en la app
2. Busca la sección **"Alarma de batería completa"**
3. Activa **"Activar alarma al 100%"**
4. Elige el sonido que prefieras de la lista
5. Usa el botón ▶️ para previsualizar cada sonido

### Ejecución de la Aplicación

Ejecuta la aplicación directamente:

```powershell
flutter pub get
flutter run
```

## 🎵 Características de la Alarma

- **Sonido continuo**: Se reproduce en bucle hasta que la desactives
- **Pantalla de alarma**: Aparece automáticamente al llegar al 100%
- **Acción Snooze 5m**: Desde la notificación puedes posponer la alarma 5 minutos
- **Opciones**:
  - Desactivar alarma completamente
  - Posponer (5, 10, 15, 30 minutos)
- **Configuración**: Puedes activar/desactivar desde Configuración

## 🔧 Solución de Problemas

### La alarma no suena
1. Verifica que el archivo esté en `assets/sounds/alarm_battery.mp3`
2. Asegúrate de que el nombre sea exactamente `alarm_battery.mp3`
3. Ejecuta `flutter clean` y luego `flutter pub get`
4. Verifica el volumen del dispositivo

### El archivo no se encuentra
Si ves errores sobre el archivo faltante:
1. Confirma que la ruta sea correcta
2. Ejecuta: `flutter pub get`
3. Reinicia la aplicación

## 📱 Uso de la Alarma

1. **Configuración**: Ve a Configuración → Alarma de batería completa
2. **Activar**: Activa el switch "Activar alarma al 100%"
3. **Cargar**: Conecta tu teléfono al cargador
4. **Esperar**: Cuando llegue al 100%, sonará la alarma
5. **Desactivar**: Toca "DESACTIVAR ALARMA" o desconecta el cargador
6. **Snooze rápido**: Pulsa "Snooze 5m" en la notificación para posponerla

## 🛰 Monitoreo en Segundo Plano

Para recibir la alarma aunque la app esté cerrada o el teléfono bloqueado:

1. Abre **Configuración** → Sección **"Monitoreo en segundo plano"**
2. Activa el switch **"Monitoreo continuo"**
3. Se mostrará una notificación persistente indicando que el servicio está activo
4. Cuando la batería llegue al 100%, el servicio disparará la alarma / notificación full‑screen

### Intervalo de Verificación
Puedes ajustar el intervalo (entre 5 y 60 segundos) en Configuración. Intervalos cortos ofrecen detección más rápida pero pueden incrementar ligeramente el uso de recursos. Un valor entre 15–30s es un buen equilibrio.

### Requisitos
- Permisos de notificación aceptados (Android 13+ los solicita al inicio)
- Permiso de ejecución en segundo plano (el servicio se ejecuta como foreground service)
- Optimización de batería desactivada para la app en algunos fabricantes (Xiaomi, Huawei, Samsung con “Protección de apps”)

### Reinicio del Dispositivo
Si el teléfono se reinicia y el servicio estaba activo, se reprograma gracias a la opción `autoRunOnBoot`. Si no ves la notificación del servicio tras reiniciar, abre la app para reactivarlo manualmente.

### Cómo Detenerlo
- Desde la propia notificación tocando el botón **"Detener"**
- Desactivando el switch en Configuración

### Verificación Rápida
Puedes comprobar si el servicio está activo mirando:
- El indicador de estado en la sección de Configuración
- La notificación persistente “Monitoreando batería”

### Problemas Comunes
| Problema | Posible Causa | Solución |
|----------|---------------|----------|
| No suena la alarma en segundo plano | Servicio detenido | Revisa el switch y la notificación persistente |
| Se detiene solo tras unos minutos | Restricción del fabricante | Excluye la app de ahorro de energía |
| No reaparece tras reinicio | Optimización agresiva | Abre la app y re-activa el servicio |
| Notificación del servicio no aparece | Permisos denegados | Revisa permisos de notificación en Ajustes |
| Diálogo de exclusión no muestra opción | Fabricante bloquea solicitud directa | Usa botón "Ajustes" y excluye manualmente |

---

## 💡 Consejos

- Prueba diferentes sonidos de alarma hasta encontrar uno que te guste
- El sonido debe ser lo suficientemente fuerte para escucharlo
- Si no quieres la alarma, simplemente desactívala en Configuración
- La alarma respeta el horario "No molestar" si está activado

---

**¡Disfruta de Battery Guardian y cuida la vida útil de tu batería!** 🔋💚
