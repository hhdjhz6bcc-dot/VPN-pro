import NetworkExtension
import SwiftyXrayKit

final class PacketTunnelProvider: NEPacketTunnelProvider {
    private var xrayTunnel: XRayTunnel?

    override func startTunnel(options: [String: NSObject]?, completionHandler: @escaping (Error?) -> Void) {
        guard
            let tunnelProtocol = protocolConfiguration as? NETunnelProviderProtocol,
            let link = tunnelProtocol.providerConfiguration?["shareLink"] as? String,
            link.hasPrefix("vless://") || link.hasPrefix("vmess://") || link.hasPrefix("trojan://")
        else {
            completionHandler(TunnelError.missingConfiguration)
            return
        }

        let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
        let ipv4 = NEIPv4Settings(addresses: ["10.0.0.2"], subnetMasks: ["255.255.255.0"])
        ipv4.includedRoutes = [NEIPv4Route.default()]
        settings.ipv4Settings = ipv4
        settings.dnsSettings = NEDNSSettings(servers: ["1.1.1.1", "8.8.8.8"])

        setTunnelNetworkSettings(settings) { [weak self] error in
            guard let self, error == nil else {
                completionHandler(error ?? TunnelError.providerUnavailable)
                return
            }
            Task {
                do {
                    let shared = FileManager.default.containerURL(
                        forSecurityApplicationGroupIdentifier: "group.com.vpnpro.client"
                    )
                    let dataDir = (shared ?? FileManager.default.temporaryDirectory)
                        .appendingPathComponent("XrayData", isDirectory: true)
                    try FileManager.default.createDirectory(at: dataDir, withIntermediateDirectories: true)
                    let finalConfig = dataDir.appendingPathComponent("xray-final.json")
                    let tunnel = XRayTunnel(packetFlow: self.packetFlow)
                    try await tunnel.run(
                        dataDir: dataDir,
                        config: .url(link),
                        finalConfigPath: finalConfig
                    )
                    self.xrayTunnel = tunnel
                    completionHandler(nil)
                } catch {
                    completionHandler(error)
                }
            }
        }
    }

    override func stopTunnel(with reason: NEProviderStopReason, completionHandler: @escaping () -> Void) {
        Task {
            await xrayTunnel?.stop()
            xrayTunnel = nil
            completionHandler()
        }
    }

    private enum TunnelError: LocalizedError {
        case missingConfiguration
        case providerUnavailable

        var errorDescription: String? {
            switch self {
            case .missingConfiguration: return "Не найдена корректная VPN-ссылка VLESS, VMess или Trojan."
            case .providerUnavailable: return "Не удалось запустить VPN-туннель."
            }
        }
    }
}
