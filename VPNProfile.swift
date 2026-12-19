import Foundation

enum VPNProtocol: String, CaseIterable, Identifiable {
    case vless = "VLESS"
    case vmess = "VMess"
    case trojan = "Trojan"
    case wireGuard = "WireGuard"
    case openVPN = "OpenVPN"

    var id: String { rawValue }

    var tintName: String {
        switch self {
        case .vless, .vmess, .trojan: return "Xray Core"
        case .wireGuard: return "WireGuardKit"
        case .openVPN: return "OpenVPNAdapter"
        }
    }
}

struct VPNProfile: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var protocolType: VPNProtocol
    var source: String
    var server: String
    var isImportedFile: Bool = false

    enum CodingKeys: String, CodingKey {
        case id, name, protocolType, source, server, isImportedFile
    }
}

extension VPNProtocol: Codable {}
