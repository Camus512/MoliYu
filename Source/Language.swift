import Foundation

enum AppLanguage: String, CaseIterable {
    case english = "en"
    case chinese = "zh-Hans"

    // UI state belongs to the main thread. Chat captures a copy before starting a request.
    static var current: AppLanguage = .chinese
    static let preference = "uiLanguage"

    var name: String { self == .english ? "English" : "简体中文" }
    var script: String { self == .english ? "English" : "台词" }

    static func resolve(saved: String?, preferred: [String] = Locale.preferredLanguages) -> AppLanguage {
        if let saved, let choice = AppLanguage(rawValue: saved) { return choice }
        let primary = preferred.first?.lowercased().prefix { $0 != "-" && $0 != "_" }
        return primary == "zh" || primary == "yue" ? .chinese : .english
    }

    func text(_ chinese: String, _ english: String) -> String {
        self == .chinese ? chinese : english
    }
}

func L(_ chinese: String, _ english: String) -> String {
    AppLanguage.current.text(chinese, english)
}
