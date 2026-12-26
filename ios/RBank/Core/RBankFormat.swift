import Foundation

enum RBankFormat {
    private static let germanLocale = Locale(identifier: "de_DE")

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = germanLocale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter
    }()

    private static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = germanLocale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "dd.MM.yyyy, HH:mm"
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = germanLocale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let monthYearFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = germanLocale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "MMMM yyyy"
        return formatter
    }()

    static func date(_ date: Date) -> String {
        dateFormatter.string(from: date)
    }

    static func dateTime(_ date: Date) -> String {
        dateTimeFormatter.string(from: date)
    }

    static func time(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    static func monthYear(_ date: Date) -> String {
        monthYearFormatter.string(from: date)
    }

    static func relativeDayTitle(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return "Heute" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return "Gestern"
        }
        return dateFormatter.string(from: date)
    }

    static func percent(_ rate: Double) -> String {
        let number = String(format: "%.2f", locale: germanLocale, rate)
        return "\(number) %"
    }

    static func compactPercent(_ rate: Double) -> String {
        let number = String(format: "%.2f", locale: germanLocale, rate)
        return "\(number)%"
    }
}

enum RBankValidators {
    static func isPIN(_ value: String) -> Bool {
        value.count >= AppConfig.minimumPINLength
            && value.count <= AppConfig.maximumPINLength
            && value.allSatisfy { $0.isASCII && $0.isNumber }
    }

    static func isCustomerId(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.count == 8 && trimmed.allSatisfy { $0.isASCII && $0.isNumber }
    }

    static func looksLikeEmail(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.range(
            of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#,
            options: [.regularExpression]
        ) != nil
    }

    static func limitedText(_ value: String, limit: Int) -> String {
        String(value.prefix(limit))
    }
}
