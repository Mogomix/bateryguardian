# Guía de Contribución 🤝

¡Gracias por tu interés en contribuir a Battery Guardian! Este documento te guiará en el proceso.

## 📋 Tabla de Contenidos

- [Código de Conducta](#código-de-conducta)
- [¿Cómo puedo contribuir?](#cómo-puedo-contribuir)
- [Configuración del Entorno](#configuración-del-entorno)
- [Proceso de Pull Request](#proceso-de-pull-request)
- [Guía de Estilo](#guía-de-estilo)
- [Estructura de Commits](#estructura-de-commits)

## 📜 Código de Conducta

Este proyecto sigue el [Contributor Covenant](https://www.contributor-covenant.org/). Al participar, se espera que mantengas un ambiente respetuoso y colaborativo.

## 🎯 ¿Cómo puedo contribuir?

### 🐛 Reportar Bugs

Si encuentras un bug, abre un [Issue](../../issues) con:

- **Título descriptivo**
- **Pasos para reproducir** el problema
- **Comportamiento esperado** vs **comportamiento actual**
- **Screenshots/videos** si aplica
- **Versión de Android** y detalles del dispositivo
- **Logs** relevantes (si hay crashes)

### 💡 Sugerir Mejoras

Para nuevas features o mejoras:

1. Verifica que no exista un Issue similar
2. Abre un Issue con etiqueta `enhancement`
3. Describe claramente:
   - El problema que resuelve
   - Cómo funcionaría la solución
   - Casos de uso
   - Mockups/wireframes si aplica

### 🔧 Contribuir con Código

1. **Fork** el repositorio
2. **Clona** tu fork localmente
3. **Crea una rama** desde `main`:
   ```bash
   git checkout -b feature/nombre-descriptivo
   # o
   git checkout -b fix/descripcion-del-bug
   ```
4. **Haz tus cambios**
5. **Prueba exhaustivamente**
6. **Commit** siguiendo las convenciones
7. **Push** a tu fork
8. Abre un **Pull Request**

## 🛠️ Configuración del Entorno

### Requisitos

- Flutter SDK 3.9.2+
- Android Studio / VS Code
- Dispositivo Android físico (recomendado) o emulador
- Git

### Setup

```bash
# Clonar tu fork
git clone https://github.com/tu-usuario/battery-guardian.git
cd battery-guardian

# Agregar upstream remoto
git remote add upstream https://github.com/usuario-original/battery-guardian.git

# Instalar dependencias
flutter pub get

# Verificar que todo funciona
flutter test
flutter run
```

## 🔄 Proceso de Pull Request

### Antes de enviar

- ✅ Los tests pasan: `flutter test`
- ✅ No hay errores de análisis: `flutter analyze`
- ✅ El código está formateado: `dart format .`
- ✅ Agregaste tests para nuevas funcionalidades
- ✅ Actualizaste documentación si es necesario
- ✅ Tu rama está actualizada con `main`

### Template del PR

```markdown
## 📝 Descripción

Breve descripción de los cambios

## 🎯 Tipo de cambio

- [ ] Bug fix
- [ ] Nueva feature
- [ ] Breaking change
- [ ] Documentación

## 🧪 Testing

Describe cómo probaste los cambios

## 📸 Screenshots

Si aplica, agrega capturas de pantalla

## ✅ Checklist

- [ ] Tests pasando
- [ ] Código formateado
- [ ] Documentación actualizada
- [ ] No hay warnings de análisis
```

## 🎨 Guía de Estilo

### Dart/Flutter

- **Sigue las [convenciones oficiales de Dart](https://dart.dev/guides/language/effective-dart)**
- **Usa `dart format`** antes de cada commit
- **Nombres descriptivos**: Variables, funciones y clases deben ser auto-explicativas
- **Comentarios**: Usa `///` para documentación pública, `//` para comentarios internos
- **Constantes**: Usa `const` siempre que sea posible para optimización

### Arquitectura

- **Provider pattern** para estado global
- **Servicios** para lógica de negocio (separados de UI)
- **Modelos** inmutables cuando sea posible
- **Widgets**: Prefiere StatelessWidget sobre StatefulWidget cuando no necesites estado local

### UI/UX

- **AppColors**: Usa siempre `AppColors` del sistema de diseño (no hardcodear colores)
- **Espaciado**: Múltiplos de 8px (8, 16, 24, 32...)
- **Jerarquía de botones**:
  - Primary: `ElevatedButton` con `AppColors.primary`
  - Secondary: `OutlinedButton`
  - Tertiary: `TextButton`
- **Animaciones**: Solo para momentos importantes (evitar excesos)

### Kotlin (Android)

- Sigue [convenciones de Kotlin](https://kotlinlang.org/docs/coding-conventions.html)
- Documenta canales nativos y BroadcastReceivers
- Manejo de errores con try-catch y logs

## 📝 Estructura de Commits

Usamos [Conventional Commits](https://www.conventionalcommits.org/):

```
<tipo>: <descripción corta>

[cuerpo opcional]

[footer opcional]
```

### Tipos

- `feat:` Nueva funcionalidad
- `fix:` Corrección de bug
- `docs:` Solo cambios en documentación
- `style:` Formateo, punto y coma faltantes (sin cambio de código)
- `refactor:` Refactorización sin cambiar funcionalidad
- `test:` Agregar o modificar tests
- `chore:` Cambios en build, dependencias, etc.

### Ejemplos

```bash
feat: agregar soporte para límite de carga personalizado

fix: corregir crash al desconectar cargador rápidamente

docs: actualizar README con instrucciones de build

refactor: extraer lógica de notificaciones a servicio separado

test: agregar tests para BatteryMonitorService
```

## 🧪 Testing

### Escribir Tests

- **Unit tests**: Para lógica de negocio (servicios, providers)
- **Widget tests**: Para componentes UI complejos
- **Integration tests**: Para flujos completos (si aplica)

### Ejecutar Tests

```bash
# Todos los tests
flutter test

# Con cobertura
flutter test --coverage

# Específicos
flutter test test/providers/battery_provider_test.dart

# Watch mode (re-ejecuta en cambios)
flutter test --watch
```

### Mínimos

- **Cobertura**: >80% para nuevas features
- **Tests pasando**: 100% antes de PR

## 📞 ¿Necesitas Ayuda?

- 💬 Abre un [Discussion](../../discussions)
- 🐛 Reporta un [Issue](../../issues)
- 📧 Contacta al mantenedor

## 🎉 ¡Gracias!

Tu contribución, sin importar el tamaño, hace que Battery Guardian sea mejor. ¡Apreciamos tu tiempo y esfuerzo!

---

**Happy Coding! 🚀**
