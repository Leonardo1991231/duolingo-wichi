# Revisión funcional de Wichí Fácil

## Base y alcance

La revisión parte de `audit/mejoras-estabilidad-2026` (`7fcf0cb`). Se inventariaron las carpetas del repositorio y se revisaron el arranque, la navegación, las lecciones, el asistente, el progreso, los juegos, el diccionario, la comunidad y el perfil. Los archivos generados de cada plataforma y los recursos gráficos se identificaron como tales. Esta revisión no sustituye las pruebas en dispositivos reales.

## Correcciones de esta rama

- El banco de palabras acepta cada alternativa de una respuesta separada por `/`, y las opciones completas siguen siendo válidas.
- El asistente cuenta únicamente los módulos de aprendizaje al informar misiones completadas. Los juegos no aumentan ese contador.
- Las pruebas cubren alternativas, disponibilidad de respuestas en las cuatro preguntas actuales y conteo de misiones.

## Observaciones pendientes

- El catálogo de ejercicios no tiene audios asignados. La incorporación de grabaciones y traducciones requiere material autorizado y revisión lingüística local.
- El formulario del diccionario permite seleccionar una imagen y grabar voz, pero actualmente solo publica texto. La pantalla informa esta limitación.
- Las pruebas automatizadas no verifican por sí solas la reproducción, la cámara, el inicio de sesión ni la experiencia completa en Android o iOS.
- El repaso personalizado experimental se mantiene en su rama separada. Esta rama conserva la estabilidad de la base revisada.

## Verificación

Ejecutar `flutter pub get`, `flutter analyze` y `flutter test`. El análisis del proyecto puede mostrar advertencias de código existente. Para validar una plataforma, compilar y probar en el dispositivo correspondiente.
