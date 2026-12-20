import Foundation

/// A WireGuard config in the usual wg-quick text format, parsed without any WireGuard library
/// so both the app and the tunnel extension can use it.
struct WGConfig {
    struct Peer {
        var publicKey = ""
        var presharedKey: String?
        var endpoint: String?
        var allowedIPs: [String] = []
        var keepalive: UInt16?
    }
    var privateKey = ""
    var addresses: [String] = []
    var dns: [String] = []
    var mtu: UInt16?
    var listenPort: UInt16?
    var peers: [Peer] = []

    enum ParseError: LocalizedError {
        case notWireGuard, missing(String), bad(String)
        var errorDescription: String? {
            switch self {
            case .notWireGuard: return L("This is not a WireGuard config.", "Tai ne WireGuard konfigūracija.")
            case .missing(let k): return L("The config has no \(k).", "Konfigūracijoje nėra \(k).")
            case .bad(let k): return L("This value is not valid: \(k)", "Netinkama reikšmė: \(k)")
            }
        }
    }

    static func isBase64Key(_ s: String) -> Bool {
        guard let d = Data(base64Encoded: s) else { return false }
        return d.count == 32
    }

    static func parse(_ text: String) throws -> WGConfig {
        guard text.range(of: "[Interface]", options: .caseInsensitive) != nil,
              text.range(of: "[Peer]", options: .caseInsensitive) != nil else { throw ParseError.notWireGuard }
        var c = WGConfig()
        var section = ""
        for raw in text.components(separatedBy: .newlines) {
            var line = raw
            if let hash = line.firstIndex(of: "#") { line = String(line[..<hash]) }
            line = line.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            if line.hasPrefix("[") {
                section = line.lowercased()
                if section == "[peer]" { c.peers.append(Peer()) }
                continue
            }
            guard let eq = line.firstIndex(of: "=") else { continue }
            let key = line[..<eq].trimmingCharacters(in: .whitespaces).lowercased()
            let value = line[line.index(after: eq)...].trimmingCharacters(in: .whitespaces)
            let list = value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if section == "[interface]" {
                switch key {
                case "privatekey": guard isBase64Key(value) else { throw ParseError.bad("PrivateKey") }; c.privateKey = value
                case "address": c.addresses += list
                case "dns": c.dns += list
                case "mtu": c.mtu = UInt16(value)
                case "listenport": c.listenPort = UInt16(value)
                default: break
                }
            } else if section == "[peer]", !c.peers.isEmpty {
                let i = c.peers.count - 1
                switch key {
                case "publickey": guard isBase64Key(value) else { throw ParseError.bad("PublicKey") }; c.peers[i].publicKey = value
                case "presharedkey": guard isBase64Key(value) else { throw ParseError.bad("PresharedKey") }; c.peers[i].presharedKey = value
                case "endpoint": c.peers[i].endpoint = value
                case "allowedips": c.peers[i].allowedIPs += list
                case "persistentkeepalive": c.peers[i].keepalive = UInt16(value)
                default: break
                }
            }
        }
        if c.privateKey.isEmpty { throw ParseError.missing("PrivateKey") }
        if c.addresses.isEmpty { throw ParseError.missing("Address") }
        if c.peers.isEmpty || c.peers[0].publicKey.isEmpty { throw ParseError.missing("[Peer] PublicKey") }
        if c.peers[0].endpoint == nil { throw ParseError.missing("Endpoint") }
        for i in c.peers.indices where c.peers[i].allowedIPs.isEmpty { c.peers[i].allowedIPs = ["0.0.0.0/0"] }
        return c
    }

    var endpointHost: String {
        guard let e = peers.first?.endpoint else { return "" }
        if e.hasPrefix("["), let close = e.firstIndex(of: "]") { return String(e[e.index(after: e.startIndex)..<close]) }
        return e.split(separator: ":").dropLast().joined(separator: ":")
    }
}

/// Simple strings in three languages: Lithuanian or Russian when the phone uses them, else English.
let RU_STRINGS: [String: String] = [
    "0 B/s": "0 Б/с",
    "Add a server first.": "Сначала добавь сервер.",
    "Add a server to start": "Добавь сервер, чтобы начать",
    "Add a server": "Добавить сервер",
    "Add": "Добавить",
    "Cancel": "Отмена",
    "Close": "Закрыть",
    "Connecting…": "Подключение…",
    "DOWNLOAD": "ЗАГРУЗКА",
    "Data through Veil: ": "Данных через Veil: ",
    "Delete": "Удалить",
    "Edit": "Изменить",
    "Name (for example Home)": "Название (например, Дом)",
    "Name": "Название",
    "No server yet": "Сервера пока нет",
    "Not protected": "Не защищено",
    "Open a .conf file": "Открыть файл .conf",
    "Paste the config": "Вставить конфигурацию",
    "Point the camera at the Veil QR code": "Наведи камеру на QR-код Veil",
    "Protected": "Защищено",
    "Reaching your server": "Подключаемся к твоему серверу",
    "Remove this server?": "Удалить этот сервер?",
    "Remove": "Удалить",
    "SERVER": "СЕРВЕР",
    "SESSION": "СЕАНС",
    "Save": "Сохранить",
    "Scan a QR code": "Сканировать QR-код",
    "Server ": "Сервер ",
    "Server added": "Сервер добавлен",
    "Servers": "Серверы",
    "Settings · Language": "Настройки · Язык",
    "Tap to connect": "Нажми, чтобы подключиться",
    "The server is not answering yet. Check that it is running and the port is open.": "Сервер пока не отвечает. Проверь, что он включён и порт открыт.",
    "This QR code is not a VPN config.": "Этот QR-код — не конфигурация VPN.",
    "This is not a valid WireGuard config": "Это неверная конфигурация WireGuard",
    "UPLOAD": "ОТДАЧА",
    "Veil is a free, open-source VPN app built on WireGuard.": "Veil — бесплатное VPN-приложение с открытым кодом на основе WireGuard.",
    "Version ": "Версия ",
    "Disconnecting…": "Отключение…",
    "Done": "Готово",
    "For example Home": "Например, Дом",
    "Config": "Конфигурация",
    "Rename": "Переименовать",
    "The camera is not available.": "Камера недоступна.",
    "This is not a WireGuard config.": "Это не конфигурация WireGuard.",
    "A VPN app must be signed with an Apple Developer account to connect.": "Чтобы VPN-приложение могло подключаться, оно должно быть подписано аккаунтом Apple Developer.",
    "A free, open-source VPN app built on WireGuard. Your traffic goes encrypted through your own server.": "Бесплатное VPN-приложение с открытым кодом на основе WireGuard. Твой трафик идёт в зашифрованном виде через твой собственный сервер."
]
var phoneLang: String {
    let l = Locale.preferredLanguages.first ?? "en"
    if l.hasPrefix("lt") { return "lt" }
    if l.hasPrefix("ru") || l.hasPrefix("uk") || l.hasPrefix("be") { return "ru" }
    return "en"
}
func L(_ en: String, _ lt: String) -> String {
    switch phoneLang {
    case "lt": return lt
    case "ru": return RU_STRINGS[en] ?? en
    default: return en
    }
}

enum Veil {
    static let providerBundleID = "com.vakajank.veil.tunnel"
    static let configKey = "wgQuickConfig"
}
