import SwiftUI
import UIKit

@MainActor
func hideKeyboard() {
    UIApplication.shared.sendAction(
        #selector(UIResponder.resignFirstResponder),
        to: nil,
        from: nil,
        for: nil
    )
}

// MARK: - Marke

struct RBankMark: View {
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x154D7A), Color(hex: 0x022448)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            Image(systemName: "building.columns.fill")
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(.white)
                .overlay(alignment: .bottomTrailing) {
                    Circle()
                        .fill(Color.rbankCyan)
                        .frame(width: size * 0.16, height: size * 0.16)
                        .offset(x: size * 0.08, y: size * 0.06)
                }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: - Flächen und Typografie

struct SurfaceCard<Content: View>: View {
    private let padding: CGFloat
    private let content: () -> Content

    init(padding: CGFloat = 16, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.rbankSurface)
            )
    }
}

struct RBankSectionTitle: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.rbankLabel)
            Spacer(minLength: 12)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rbankAccent)
                    .frame(minHeight: 44)
            }
        }
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var valueColor: Color = .rbankLabel

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Color.rbankSecondaryLabel)
            Spacer(minLength: 12)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(valueColor)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

struct StatusChip: View {
    let text: String
    var tone: RBankTone = .neutral

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(tone.foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(tone.background))
    }
}

struct MessageBanner: View {
    let text: String
    var tone: RBankTone = .negative
    var icon: String? = nil

    private var resolvedIcon: String {
        if let icon { return icon }
        switch tone {
        case .positive: return "checkmark.circle.fill"
        case .negative: return "exclamationmark.triangle.fill"
        case .warning: return "exclamationmark.circle.fill"
        case .accent: return "info.circle.fill"
        case .purple: return "info.circle.fill"
        case .neutral: return "info.circle.fill"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: resolvedIcon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tone.foreground)
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(tone.foreground)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(tone.background))
    }
}

// MARK: - Buttons

struct RBankPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(Color.rbankOnAccent)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 20)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.rbankAccent)
            )
            .opacity(isEnabled ? (configuration.isPressed ? 0.82 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct RBankSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(Color.rbankAccent)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 20)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.rbankAccent.opacity(configuration.isPressed ? 0.2 : 0.12))
            )
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct RBankDestructiveButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(Color.rbankNegative)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 20)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.rbankNegative.opacity(configuration.isPressed ? 0.22 : 0.12))
            )
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension View {
    func rbankPrimaryButton() -> some View {
        buttonStyle(RBankPrimaryButtonStyle())
    }

    func rbankSecondaryButton() -> some View {
        buttonStyle(RBankSecondaryButtonStyle())
    }

    func rbankDestructiveButton() -> some View {
        buttonStyle(RBankDestructiveButtonStyle())
    }

    func rbankKeyboardDone() -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Fertig") {
                    hideKeyboard()
                }
            }
        }
    }
}

// MARK: - Zustände

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: icon)
        } description: {
            Text(message)
        } actions: {
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .rbankPrimaryButton()
                    .frame(maxWidth: 260)
            }
        }
    }
}

struct ErrorStateView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        EmptyStateView(
            icon: "wifi.exclamationmark",
            title: "Nicht geladen",
            message: message,
            actionTitle: "Erneut versuchen",
            action: retry
        )
    }
}

struct LoadingCard: View {
    var rows: Int = 4

    var body: some View {
        SurfaceCard {
            VStack(spacing: 18) {
                ForEach(0..<rows, id: \.self) { index in
                    HStack(spacing: 12) {
                        Circle()
                            .fill(Color.rbankFill)
                            .frame(width: 40, height: 40)
                        VStack(alignment: .leading, spacing: 8) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.rbankFill)
                                .frame(height: 12)
                                .frame(maxWidth: index.isMultiple(of: 2) ? 170 : 130, alignment: .leading)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.rbankFill)
                                .frame(height: 9)
                                .frame(maxWidth: 90, alignment: .leading)
                        }
                        Spacer(minLength: 0)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.rbankFill)
                            .frame(width: 64, height: 12)
                    }
                }
            }
            .redacted(reason: .placeholder)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Inhalte werden geladen")
    }
}

// MARK: - Eingaben

struct AmountField: View {
    let title: String
    let currencyLabel: String
    @Binding var text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            TextField("0,00", text: $text)
                .keyboardType(.decimalPad)
                .font(.system(.largeTitle, design: .default, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(Color.rbankLabel)
                .textFieldStyle(.plain)
                .accessibilityLabel(title)
            Text(currencyLabel)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.rbankSecondaryLabel)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.rbankSurface)
        )
    }
}

struct PinField: View {
    let title: String
    @Binding var pin: String

    var body: some View {
        SecureField(title, text: $pin)
            .keyboardType(.numberPad)
            .textContentType(.oneTimeCode)
            .font(.system(.title2, design: .rounded, weight: .semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.rbankLabel)
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.rbankSurface)
            )
            .onChange(of: pin) { _, newValue in
                let filtered = String(
                    newValue
                        .filter { $0.isASCII && $0.isNumber }
                        .prefix(AppConfig.maximumPINLength)
                )
                if filtered != newValue {
                    pin = filtered
                }
            }
    }
}

struct IconBadge: View {
    let systemName: String
    var tint: Color = .rbankAccent
    var size: CGFloat = 40
    var filled: Bool = false

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(filled ? Color.rbankOnAccent : tint)
            .frame(width: size, height: size)
            .background(
                Circle().fill(filled ? tint : tint.opacity(0.12))
            )
            .accessibilityHidden(true)
    }
}
