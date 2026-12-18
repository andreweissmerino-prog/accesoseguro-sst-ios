# AccesoSeguro SST — Aplicación Nativa para iOS (iPhone / iPad)

Proyecto nativo en **SwiftUI + WKWebView** (iOS 15.0+) idéntico en funciones al APK de Android:
- URL de Google Apps Script (`/exec`) configurable la primera vez (con botón **Pegar** y menú ⚙).
- Guardado automático en tu base de datos de Google Sheets/Drive (sin tocar `Code.gs`).
- Sincronización automática en tiempo real al usar `index-tiempo-real.html` en Apps Script.
- Permisos nativos de cámara (`NSCameraUsageDescription`) y fototeca para escáner QR, fotos vehiculares y carga de PDFs EMO/SCTR.
- Exportación nativa de reportes **PDF** y **Excel (`.xlsx`)** mediante `iOSBridge` (abre la hoja de compartir de iOS para guardar en *Archivos*, WhatsApp o correo).
- Modo pantalla siempre encendida para garita/monitor y reconexión automática al recuperar señal (`NWPathMonitor`).

## Opción 1: Compilar e instalar desde Mac con Xcode
1. Abre `AccesoSeguroSST.xcodeproj` en **Xcode 15+**.
2. Selecciona el target **AccesoSeguroSST → Signing & Capabilities** y elige tu **Team** (sirve incluso un Apple ID gratuito para pruebas, o una cuenta Apple Developer para TestFlight/App Store).
3. Conecta tu iPhone por cable y presiona **Run (⌘R)**, o ve a **Product → Archive → Distribute App** para exportar el `.ipa` firmado.

## Opción 2: Generar el archivo `.ipa` gratis en la nube SIN Mac (GitHub Actions)
1. Sube el contenido de esta carpeta a un repositorio en GitHub.
2. En la pestaña **Actions**, ejecuta el flujo **Build iOS IPA (AccesoSeguro SST)**.
3. En ~2 minutos descarga el artefacto `AccesoSeguro-SST-v1.0.0-unsigned.ipa`.
4. Instálalo en tu iPhone con **Sideloadly** o **AltStore** (firmándolo con tu Apple ID), o fírmalo con tu certificado Apple Developer / enterprise.

## Opción 3: Usarlo hoy mismo en iPhone sin compilar (Modo App Safari)
1. Asegúrate de haber pegado `index-tiempo-real.html` en tu proyecto de Google Apps Script e implementado la Web App.
2. Abre tu URL `/exec` en **Safari** en el iPhone.
3. Toca **Compartir → Agregar a pantalla de inicio** (*Add to Home Screen*). Se instalará con ícono propio y pantalla completa en tiempo real.
