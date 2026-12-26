import Foundation

enum Money {
    private static let germanLocale = Locale(identifier: "de_DE")

    private static let euroFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = germanLocale
        formatter.numberStyle = .currency
        formatter.currencyCode = "EUR"
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    private static let airFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = germanLocale
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    static func euro(_ cents: Int) -> String {
        euroFormatter.string(from: NSNumber(value: Double(cents) / 100)) ?? String(format: "%.2f €", Double(cents) / 100)
    }

    static func air(_ hundredths: Int) -> String {
        let number = airFormatter.string(from: NSNumber(value: Double(hundredths) / 100)) ?? "\(Double(hundredths) / 100)"
        return "\(number) AIR"
    }

    static func amount(_ value: Int, currency: Currency) -> String {
        currency == .eur ? euro(value) : air(value)
    }

    /// Bearbeitbarer Betrag ohne Tausendertrennzeichen, z. B. "1250,50".
    static func editableInput(_ cents: Int) -> String {
        let absolute = abs(cents)
        return String(format: "%d,%02d", absolute / 100, absolute % 100)
    }

    static func signed(_ amount: Int, direction: TransactionDirection, currency: Currency) -> String {
        let prefix = direction == .incoming ? "+" : "−"
        return prefix + self.amount(abs(amount), currency: currency)
    }

    /// Liest einen Betrag in Cent. Akzeptiert deutsches Komma und englischen Punkt.
    /// Mehr als zwei Nachkommastellen oder mehrere Trennzeichen sind ungültig.
    static func parseCents(_ input: String) -> Int? {
        var cleaned = input
            .replacingOccurrences(of: "€", with: "")
            .replacingOccurrences(of: "AIR", with: "", options: .caseInsensitive)
        cleaned = cleaned.filter { !$0.isWhitespace }
        guard !cleaned.isEmpty else { return nil }
        guard cleaned.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == "," || $0 == ".") }) else {
            return nil
        }

        let separators = cleaned.filter { $0 == "," || $0 == "." }
        guard separators.count <= 1 else { return nil }
        guard let separator = separators.first else {
            guard let euros = Int(cleaned) else { return nil }
            return checkedCents(euros: euros, fraction: 0)
        }

        let parts = cleaned.split(separator: separator, omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        let euroPart = String(parts[0])
        let fractionPart = String(parts[1])
        guard fractionPart.count <= 2 else { return nil }
        guard !(euroPart.isEmpty && fractionPart.isEmpty) else { return nil }
        guard euroPart.isEmpty || euroPart.allSatisfy({ $0.isNumber }) else { return nil }
        guard fractionPart.allSatisfy({ $0.isNumber }) else { return nil }
        guard let euros = Int(euroPart.isEmpty ? "0" : euroPart) else { return nil }
        let paddedFraction = fractionPart.padding(toLength: 2, withPad: "0", startingAt: 0)
        guard let fraction = Int(paddedFraction) else { return nil }
        return checkedCents(euros: euros, fraction: fraction)
    }

    private static func checkedCents(euros: Int, fraction: Int) -> Int? {
        let (euroCents, overflow) = euros.multipliedReportingOverflow(by: 100)
        guard !overflow else { return nil }
        let (total, addOverflow) = euroCents.addingReportingOverflow(fraction)
        guard !addOverflow else { return nil }
        return total
    }
}
