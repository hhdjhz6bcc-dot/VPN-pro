import Foundation

enum ConfigImportError: LocalizedError {
    case unsupportedFormat
    case invalidLink
    case invalidFile
    case emptySubscription
    case subscriptionRequestFailed

    var errorDescription: String? {
        switch self {
        case .unsupportedFormat: return "Формат пока не поддерживается."
        case .invalidLink: return "Не удалось распознать VPN-ссылку."
        case .invalidFile: return "Файл конфигурации пустой или некорректный."
        case .emptySubscription: return "В подписке не найдено поддерживаемых серверов."
        case .subscriptionRequestFailed: return "Не удалось загрузить подписку. Проверьте ссылку и интернет."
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

    static func fetchSubscription(_ raw: String) async throws -> [VPNProfile] {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: value),
              let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http" else {
            throw ConfigImportError.invalidLink
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 25
        request.setValue("NEXORA VPN", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ConfigImportError.subscriptionRequestFailed
        }
        guard let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode),
              let body = String(data: data, encoding: .utf8) else {
            throw ConfigImportError.subscriptionRequestFailed
        }

        let compact = body.filter { !$0.isWhitespace }
        let decoded = Data(base64Encoded: compact)
            .flatMap { String(data: $0, encoding: .utf8) } ?? body

        let profiles = decoded.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter {
                let lower = $0.lowercased()
                return lower.hasPrefix("vless://") || lower.hasPrefix("vmess://") || lower.hasPrefix("trojan://")
            }
            .compactMap { try? parseLink($0) }

        guard !profiles.isEmpty else { throw ConfigImportError.emptySubscription }
        return profiles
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
