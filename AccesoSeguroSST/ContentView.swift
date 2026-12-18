import SwiftUI
import UIKit

extension Color {
    static let slate950 = Color(red: 2/255, green: 6/255, blue: 23/255)
    static let slate900 = Color(red: 15/255, green: 23/255, blue: 42/255)
    static let slate800 = Color(red: 30/255, green: 41/255, blue: 59/255)
    static let slate700 = Color(red: 51/255, green: 65/255, blue: 85/255)
    static let slate400 = Color(red: 148/255, green: 163/255, blue: 184/255)
    static let slate200 = Color(red: 226/255, green: 232/255, blue: 240/255)
    static let amber500 = Color(red: 245/255, green: 158/255, blue: 11/255)
    static let amber400 = Color(red: 251/255, green: 191/255, blue: 36/255)
    static let emerald500 = Color(red: 16/255, green: 185/255, blue: 129/255)
    static let rose500 = Color(red: 244/255, green: 63/255, blue: 94/255)
}

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var draftUrl: String = ""
    @State private var draftKeepScreen: Bool = true
    @State private var validationError: String? = nil

    var body: some View {
        ZStack {
            Color.slate950.ignoresSafeArea()

            if appState.showSetup {
                setupView
            } else {
                webModeView
            }

            if !appState.showSetup && (!appState.isOnline || appState.pageHadError) {
                offlineOverlay
            }

            if let toast = appState.toastMessage {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.slate800.opacity(0.96))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.amber500.opacity(0.5), lineWidth: 1)
                        )
                        .cornerRadius(12)
                        .shadow(radius: 10)
                        .padding(.bottom, 28)
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            draftUrl = appState.scriptUrl
            draftKeepScreen = appState.keepScreenOn
        }
    }

    // MARK: - Vista Principal WebView
    private var webModeView: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Circle()
                    .fill(appState.isOnline ? Color.emerald500 : Color.rose500)
                    .frame(width: 8, height: 8)

                Text(appState.isOnline ? "ACCESOSEGURO SST · EN LÍNEA" : "ACCESOSEGURO SST · SIN CONEXIÓN")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(appState.isOnline ? .slate400 : .rose500)
                    .lineLimit(1)

                Spacer()

                Button(action: { appState.triggerReload() }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.amber500)
                        .frame(width: 34, height: 34)
                }
                .accessibilityLabel("Recargar")

                Button(action: {
                    draftUrl = appState.scriptUrl
                    draftKeepScreen = appState.keepScreenOn
                    validationError = nil
                    appState.showSetup = true
                }) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.slate200)
                        .frame(width: 34, height: 34)
                }
                .accessibilityLabel("Configuración")
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .background(Color.slate950)

            if appState.isLoading {
                ProgressView(value: appState.loadProgress, total: 1.0)
                    .progressViewStyle(LinearProgressViewStyle(tint: .amber500))
                    .frame(height: 3)
                    .background(Color.slate800)
            }

            Rectangle()
                .fill(Color.slate800)
                .frame(height: 1)

            WebViewContainer()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Pantalla de Configuración Inicial / Ajustes
    private var setupView: some View {
        ScrollView {
            VStack {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.amber500)
                                .frame(width: 46, height: 46)
                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.slate950)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("ACCESOSEGURO")
                                .font(.system(size: 19, weight: .heavy))
                                .foregroundColor(.white)
                            Text("Control de Acceso Operativo SST")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.amber400)
                        }
                    }

                    Text("Pega la URL de tu aplicación web publicada en Google Apps Script. Se guardará automáticamente para futuros ingresos.")
                        .font(.system(size: 13))
                        .foregroundColor(.slate400)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("URL de Google Apps Script (/exec)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.slate200)

                        HStack(spacing: 8) {
                            TextField("https://script.google.com/macros/s/.../exec", text: $draftUrl)
                                .textInputAutocapitalization(.never)
                                .disableAutocorrection(true)
                                .keyboardType(.URL)
                                .font(.system(size: 13))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .frame(height: 46)
                                .background(Color.slate950)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.slate700, lineWidth: 1)
                                )
                                .cornerRadius(12)

                            Button(action: {
                                if let pasted = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines), !pasted.isEmpty {
                                    draftUrl = pasted
                                    validationError = nil
                                    appState.showToast("URL pegada del portapapeles")
                                } else {
                                    appState.showToast("El portapapeles está vacío")
                                }
                            }) {
                                Text("Pegar")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.amber400)
                                    .padding(.horizontal, 14)
                                    .frame(height: 46)
                                    .background(Color.slate800)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.slate700, lineWidth: 1)
                                    )
                                    .cornerRadius(12)
                            }
                        }

                        if let err = validationError {
                            Text(err)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.rose500)
                        }
                    }

                    Toggle(isOn: $draftKeepScreen) {
                        Text("Mantener pantalla encendida (Garita / Monitor)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.slate200)
                    }
                    .tint(.amber500)

                    Button(action: {
                        if !appState.isValidUrl(draftUrl) {
                            validationError = "Ingresa una URL válida que inicie con https://"
                            return
                        }
                        validationError = nil
                        appState.saveConfiguration(url: draftUrl, keepScreen: draftKeepScreen)
                    }) {
                        Text("Conectar y Guardar")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.slate950)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Color.amber500)
                            .cornerRadius(12)
                    }

                    if !appState.scriptUrl.isEmpty {
                        Button(action: { appState.showSetup = false }) {
                            Text("Volver al Sistema")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.slate200)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Color.slate800)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.slate700, lineWidth: 1)
                                )
                                .cornerRadius(12)
                        }

                        Button(action: { appState.triggerClearCache() }) {
                            Text("Limpiar caché y cookies")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.slate400)
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("¿Cómo obtener la URL en Google Apps Script?")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.amber400)

                        Text("1. Abre tu proyecto en Apps Script.\n2. Clic en Implementar → Nueva implementación → Aplicación web.\n3. Ejecutar como: Yo.\n4. Quién tiene acceso: Cualquier persona.\n5. Copia la URL que termina en /exec y pégala arriba.")
                            .font(.system(size: 11))
                            .foregroundColor(.slate400)
                            .lineSpacing(3)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.slate950)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.slate700, lineWidth: 1)
                    )
                    .cornerRadius(12)
                }
                .padding(22)
                .background(Color.slate900)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.slate800, lineWidth: 1)
                )
                .cornerRadius(16)
                .padding(20)
            }
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .background(Color.slate950)
    }

    // MARK: - Overlay Sin Conexión
    private var offlineOverlay: some View {
        VStack(spacing: 14) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 38, weight: .bold))
                .foregroundColor(.rose500)

            Text("Sin conexión a internet")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.rose500)

            Text("Esperando señal para reconectar automáticamente con tu base de datos...")
                .font(.system(size: 13))
                .foregroundColor(.slate400)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Button(action: { appState.triggerReload() }) {
                Text("Reintentar ahora")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.slate950)
                    .padding(.horizontal, 24)
                    .frame(height: 44)
                    .background(Color.amber500)
                    .cornerRadius(12)
            }
            .padding(.top, 6)

            Button(action: {
                draftUrl = appState.scriptUrl
                draftKeepScreen = appState.keepScreenOn
                appState.showSetup = true
            }) {
                Text("Cambiar URL de Apps Script")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.amber400)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.slate950.opacity(0.95).ignoresSafeArea())
    }
}
