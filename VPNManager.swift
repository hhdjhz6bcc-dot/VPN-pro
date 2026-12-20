import Combine
import Foundation
import NetworkExtension

@MainActor
final class VPNManager: ObservableObject {
    @Published private(set) var status: NEVPNStatus = .disconnected
    @Published private(set) var errorMessage: String?

    private var manager: NETunnelProviderManager?
    private var statusObserver: NSObjectProtocol?

    init() {
        statusObserver = NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refreshStatus() }
        }
        refreshStatus()
    }

    deinit {
        if let statusObserver { NotificationCenter.default.removeObserver(statusObserver) }
    }

    func connect(profile: VPNProfile) async {
        guard [.vless, .vmess, .trojan].contains(profile.protocolType) else {
            errorMessage = "Сейчас поддерживаются ссылки VLESS, VMess и Trojan."
            return
        }
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            let tunnel = managers.first ?? NETunnelProviderManager()
            let proto = NETunnelProviderProtocol()
            proto.providerBundleIdentifier = "com.vpnpro.client.PacketTunnel"
            proto.serverAddress = profile.server
            proto.providerConfiguration = ["shareLink": profile.source]
            tunnel.protocolConfiguration = proto
            tunnel.localizedDescription = "NEXORA VPN"
            tunnel.isEnabled = true
            try await tunnel.saveToPreferences()
            try await tunnel.loadFromPreferences()
            manager = tunnel
            try tunnel.connection.startVPNTunnel()
            errorMessage = nil
            refreshStatus()
        } catch {
            errorMessage = error.localizedDescription
            refreshStatus()
        }
    }

    func disconnect() {
        manager?.connection.stopVPNTunnel()
        refreshStatus()
    }

    func refreshStatus() {
        if let manager {
            status = manager.connection.status
            return
        }
        Task {
            let managers = (try? await NETunnelProviderManager.loadAllFromPreferences()) ?? []
            manager = managers.first
            status = manager?.connection.status ?? .disconnected
        }
    }
}
