# Wichí Fácil

Aplicación educativa para aprender, practicar y compartir la lengua Wichí, con especial atención a la variante de Fortín Dragones, Salta.

## Objetivo

Wichí Fácil busca acompañar el aprendizaje mediante lecciones breves, ejercicios interactivos, juegos de memoria y aportes comunitarios. El contenido lingüístico debe revisarse con hablantes y referentes de la comunidad antes de presentarse como validado.

## Tecnologías

- Flutter y Dart.
- Firebase Core y Firebase Authentication (inicio de sesión con Google).
- Cloud Firestore (progreso de usuario, diccionario y propuestas de videos).
- SharedPreferences (progreso local).
- GitHub Actions (validación, APK Android y despliegue web).

## Requisitos

- Flutter estable compatible con el SDK indicado en `pubspec.yaml`.
- Java 17 para compilar Android.
- Un proyecto Firebase configurado para las plataformas que se quieran ejecutar.

## Ejecutar en desarrollo

```bash
flutter pub get
flutter analyze
flutter run
```

Para compilar:

```bash
flutter build apk --debug
flutter build web --release --base-href "/duolingo-wichi/"
```

## Firebase

La configuración de Firebase por plataforma está en `lib/firebase_options.dart`; Android también utiliza `android/app/google-services.json`.

Las reglas de Firestore están en `firestore.rules`. Las propuestas de videos se crean con estado `pendiente` y la aplicación pública consulta únicamente las que tienen estado `publicado`. La aprobación requiere un proceso administrativo confiable; no se debe habilitar la actualización pública de esos documentos para resolverlo.

Antes de desplegar cambios de reglas, revisar el impacto sobre datos y permisos existentes.

## Automatizaciones

- **Validar Flutter**: ejecuta análisis estático y compilaciones web y Android en Pull Requests hacia `main`.
- **Generar APK Android**: genera y publica el APK al actualizar `main`; actualmente utiliza la clave de depuración configurada en el secreto `ANDROID_DEBUG_KEYSTORE_BASE64`. Esto es útil para pruebas, pero no equivale a una firma de distribución de producción.
- **Despliegue Automático Wichí Fácil**: publica la versión web en GitHub Pages.
- **Deploy to Firebase Hosting on merge**: publica la versión web en Firebase Hosting.

## Criterios de contenido

Las palabras, pronunciaciones, ejemplos y traducciones deben incluir su variante y fuente cuando sea posible. Un aporte comunitario no debe mostrarse como verificado hasta que una persona competente lo haya revisado. No se deben inventar traducciones ni atribuir validaciones inexistentes.

## Estado del proyecto

El proyecto está en desarrollo. Revisar las ejecuciones de GitHub Actions y probar las funciones Firebase en un entorno de prueba antes de publicar cambios de seguridad o datos.
