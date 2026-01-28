# Icono de la Aplicación

## Instrucciones para cambiar el logo:

1. **Crea o prepara tu logo** en formato PNG con fondo transparente
2. **Dimensiones recomendadas:** 1024x1024 píxeles
3. **Guarda el archivo** como `app_icon.png` en esta carpeta (`assets/icon/`)
4. **Ejecuta el comando:**
   ```bash
   flutter pub get
   dart run flutter_launcher_icons
   ```
5. **Recompila la app:**
   ```bash
   flutter build apk --release
   ```

El logo se generará automáticamente en todos los tamaños necesarios para Android e iOS.

## Notas:
- El logo actual es el predeterminado de Flutter
- Para mejor resultado, usa un logo cuadrado con área segura en el centro
- Evita texto muy pequeño en el logo (se verá mal en tamaños pequeños)
