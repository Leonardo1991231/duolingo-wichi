# Compilar e instalar en iPhone

## Compilación automática

El flujo **Compilar iPhone sin firma** compila la aplicación para un dispositivo iOS en un servidor macOS de GitHub Actions. Se ejecuta al abrir una solicitud hacia `main` y al actualizar `main`. También se puede iniciar desde la pestaña Actions.

Al terminar, descarga el artefacto `wichi-facil-ios-sin-firmar` desde la ejecución. Contiene `Runner.app` comprimida. Esta aplicación requiere firma de Apple antes de instalarse en un iPhone.

## Instalar con Xcode

1. En un Mac con Xcode y Flutter, abre el proyecto y ejecuta `flutter pub get`.
2. Abre `ios/Runner.xcworkspace` en Xcode. Ejecuta `pod install` dentro de `ios` antes de abrirlo. El proyecto utiliza CocoaPods para resolver las dependencias de Firebase y Google Sign-In en iOS.
3. Selecciona el proyecto Runner y su equipo de Apple en **Signing & Capabilities**. El identificador de paquete debe coincidir con el registrado para la app.
4. Selecciona el iPhone conectado y ejecuta la app. Para distribuirla mediante TestFlight, crea un archivo con **Product > Archive** y utiliza **Distribute App > App Store Connect** con una cuenta habilitada.

La compilación automática sin firma sirve para verificar iOS. La distribución por TestFlight requiere una cuenta de Apple Developer y una aplicación configurada en App Store Connect. No compartas certificados ni contraseñas en el repositorio.

## Pantalla completa

En Media > Televisión, abre un canal y pulsa pantalla completa. Toca el video para recuperar los controles. Al salir se solicita orientación vertical. Verifica el comportamiento en un iPhone físico con una transmisión disponible.
