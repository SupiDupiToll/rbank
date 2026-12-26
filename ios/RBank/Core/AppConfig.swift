import Foundation

enum AppConfig {
    static let baseURL = URL(string: "https://rbank.sdtoll.de")!
    static let cardApplicationURL = URL(string: "https://vvvpdvda1t.zite.so/")!
    static let vimpayShortcutURL = URL(string: "https://www.icloud.com/shortcuts/b95fec0194cd41b58b5e52c3d4ed6acf")!
    static let vimpayRunURL = URL(string: "shortcuts://run-shortcut?name=vimpay")!
    static let minimumPINLength = 4
    static let maximumPINLength = 6
}
