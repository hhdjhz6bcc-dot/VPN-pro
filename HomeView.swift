import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    @EnvironmentObject private var store: ProfileStore
    @StateObject private var vpnManager = VPNManager()
    @State private var showAdd = false
    @State private var showImporter = false
    @State private var importError: String?

    private let purple = Color(red: 0.62, green: 0.34, blue: 0.96)

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(colors: [Color(red: 0.055, green: 0.045, blue: 0.09),
                                        Color(red: 0.12, green: 0.065, blue: 0.20),
                                        .black],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        header
                        connectionCard
                        actionButtons
                        profilesSection
                        footer
                    }
                    .padding(20)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showAdd) { AddProfileView().environmentObject(store) }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.data, .plainText],
                          allowsMultipleSelection: false,
                          onCompletion: handleImport)
            .alert("Импорт не выполнен", isPresented: Binding(
                get: { importError != nil },
                set: { if !$0 { importError = nil } }
            )) {
                Button("OK", role: .cancel) { importError = nil }
            } message: {
                Text(importError ?? "")
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("VPN").font(.system(size: 13, weight: .bold, design: .rounded)).tracking(4).foregroundStyle(purple)
                Text("NEXORA").font(.system(size: 30, weight: .black, design: .rounded)).foregroundStyle(.white)
            }
            Spacer()
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 25, weight: .semibold))
                .foregroundStyle(purple)
                .padding(14)
                .background(.white.opacity(0.07), in: Circle())
        }
        .padding(.top, 18)
    }

    private var connectionCard: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle().stroke(purple.opacity(0.18), lineWidth: 1).frame(width: 190, height: 190)
                Circle().stroke(purple.opacity(0.28), lineWidth: 1).frame(width: 158, height: 158)
                Circle().fill(LinearGradient(colors: [purple, Color(red: 0.34, green: 0.16, blue: 0.62)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 126, height: 126)
                    .shadow(color: purple.opacity(0.45), radius: 25)
                Image(systemName: "power")
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(.white)
            }
            Text(connectionStatusTitle)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.88))
            Text(connectionStatusDetail)
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.52))
                .multilineTextAlignment(.center)
            Button {
                if vpnManager.status == .connected || vpnManager.status == .connecting {
                    vpnManager.disconnect()
                } else if let profile = selectedProfile {
                    Task { await vpnManager.connect(profile: profile) }
                }
            } label: {
                Label(connectButtonTitle, systemImage: vpnManager.status == .connected ? "stop.fill" : "power")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(purple)
            .disabled(selectedProfile == nil || vpnManager.status == .disconnecting)
            if let error = vpnManager.errorMessage {
                Text(error).font(.footnote).foregroundStyle(.red).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.08), lineWidth: 1))
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button { showAdd = true } label: {
                Label("Добавить ключ", systemImage: "plus")
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent)
            .tint(purple)

            Button { showImporter = true } label: {
                Image(systemName: "doc.badge.plus")
                    .frame(width: 54, height: 54)
            }
            .buttonStyle(.bordered)
            .tint(.white.opacity(0.8))
        }
    }

    private var profilesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("МОИ СЕРВЕРЫ").font(.system(size: 12, weight: .bold)).tracking(2).foregroundStyle(.white.opacity(0.6))
                Spacer()
                Text("\(store.profiles.count)").font(.caption.monospacedDigit()).foregroundStyle(purple)
            }
            if store.profiles.isEmpty {
                Text("Здесь появятся добавленные VPN-конфигурации.")
                    .font(.system(size: 14)).foregroundStyle(.white.opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 18))
            } else {
                ForEach(store.profiles) { profile in
                    HStack(spacing: 12) {
                        Image(systemName: "server.rack")
                            .foregroundStyle(purple)
                            .frame(width: 42, height: 42)
                            .background(purple.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(profile.name).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                            Text("\(profile.protocolType.rawValue) • \(profile.server)")
                                .font(.system(size: 12)).foregroundStyle(.white.opacity(0.48))
                        }
                        Spacer()
                        Button(role: .destructive) { store.remove(profile) } label: {
                            Image(systemName: "trash").foregroundStyle(.white.opacity(0.45))
                        }
                    }
                    .padding(12)
                    .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }


    private var selectedProfile: VPNProfile? {
        store.profiles.first(where: { $0.id == store.selectedProfileID }) ?? store.profiles.first
    }

    private var connectionStatusTitle: String {
        switch vpnManager.status {
        case .connected: return "ЗАЩИЩЁННОЕ СОЕДИНЕНИЕ"
        case .connecting, .reasserting: return "ПОДКЛЮЧЕНИЕ..."
        case .disconnecting: return "ОТКЛЮЧЕНИЕ..."
        default: return selectedProfile == nil ? "ДОБАВЬТЕ СЕРВЕР" : "КОНФИГУРАЦИЯ ГОТОВА"
        }
    }

    private var connectionStatusDetail: String {
        switch vpnManager.status {
        case .connected: return "VPN-туннель активен."
        case .connecting, .reasserting: return "Устанавливаем соединение с сервером."
        case .disconnecting: return "Завершаем VPN-соединение."
        default:
            return selectedProfile == nil
                ? "Добавьте ссылку VLESS, VMess или Trojan."
                : "Выбран сервер: \(selectedProfile?.name ?? ""). Нажмите для подключения."
        }
    }

    private var connectButtonTitle: String {
        switch vpnManager.status {
        case .connected, .connecting, .reasserting: return "Отключить"
        default: return "Подключить"
        }
    }

    private var footer: some View {
        Text("NEXORA VPN • КЛИЕНТ КОНФИГУРАЦИЙ")
            .font(.system(size: 11, weight: .medium)).tracking(1)
            .foregroundStyle(.white.opacity(0.28))
            .padding(.top, 8)
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        do {
            guard let url = try result.get().first else { return }
            let granted = url.startAccessingSecurityScopedResource()
            defer { if granted { url.stopAccessingSecurityScopedResource() } }
            let data = try Data(contentsOf: url)
            let profile = try ConfigImporter.parseFile(data: data, filename: url.lastPathComponent)
            store.add(profile)
        } catch {
            importError = error.localizedDescription
        }
    }
}
