import Foundation

enum ConfigImportError: LocalizedError {
    case unsupportedFormat
    case invalidLink
    case invalidFile

    var errorDescription: String? {
        switch self {
        case .unsupportedFormat: return "Формат пока не поддерживается."
        case .invalidLink: return "Не удалось распознать VPN-ссылку."
        case .invalidFile: return "Файл конфигурации пустой или некорректный."
        }
    }
}

struct ConfigImporter {
    static func parseLink(_ raw: String) throws -> VPNProfile {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: value),
              let scheme = components.scheme?.lowercased() else {
            throw ConfigImportError.invalidLink
        }

        let type: VPNProtocol
        switch scheme {
        case "vless": type = .vless
        case "vmess": type = .vmess
        case "trojan": type = .trojan
        default: throw ConfigImportError.unsupportedFormat
        }

        let host = components.host ?? "Сервер не определён"
        let label = components.fragment?.removingPercentEncoding
        return VPNProfile(
            name: (label?.isEmpty == false ? label! : host),
            protocolType: type,
            source: value,
            server: host
        )
    }

    static func parseFile(data: Data, filename: String) throws -> VPNProfile {
        guard let text = String(data: data, encoding: .utf8),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ConfigImportError.invalidFile
        }

        let ext = URL(fileURLWithPath: filename).pathExtension.lowercased()
        switch ext {
        case "ovpn":
            return VPNProfile(name: URL(fileURLWithPath: filename).deletingPathExtension().lastPathComponent,
                              protocolType: .openVPN, source: text, server: "Из файла", isImportedFile: true)
        case "conf":
            return VPNProfile(name: URL(fileURLWithPath: filename).deletingPathExtension().lastPathComponent,
                              protocolType: .wireGuard, source: text, server: "Из файла", isImportedFile: true)
        default:
            throw ConfigImportError.unsupportedFormat
        }
    }
}
