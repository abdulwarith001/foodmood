import Foundation
import SwiftUI

/// Explicit Naira formatting helpers that render consistently regardless of device locale.
enum NairaFormat {
    private static let wholeFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        formatter.minimumFractionDigits = 0
        formatter.groupingSeparator = ","
        formatter.usesGroupingSeparator = true
        return formatter
    }()

    /// Live-formats numeric TextField input with thousand commas (e.g., "50000" -> "50,000").
    static func formatInput(_ raw: String) -> String {
        let digits = raw.filter(\.isNumber)
        guard !digits.isEmpty, let value = Decimal(string: digits) else { return "" }
        return wholeFormatter.string(from: NSDecimalNumber(decimal: value)) ?? digits
    }

    static func editableString(from amount: Decimal?) -> String {
        guard let amount, amount > 0 else { return "" }
        return wholeFormatter.string(from: NSDecimalNumber(decimal: amount)) ?? "\(Int(amount.doubleValue.rounded()))"
    }

    static func string(from amount: Decimal, includeSign: Bool = false) -> String {
        let doubleValue = NSDecimalNumber(decimal: amount).doubleValue
        return string(from: doubleValue, includeSign: includeSign)
    }

    static func string(from amount: Double, includeSign: Bool = false) -> String {
        let rounded = amount.rounded()
        let absValue = abs(rounded)
        let formatted = wholeFormatter.string(from: NSNumber(value: absValue)) ?? "\(Int(absValue))"
        if rounded < 0 {
            return "-₦\(formatted)"
        }
        if includeSign && rounded > 0 {
            return "+₦\(formatted)"
        }
        return "₦\(formatted)"
    }

    /// Parses user input like "50000", "50,000", or "₦50,000" into a non-negative Decimal.
    static func parse(_ raw: String) -> Decimal? {
        let cleaned = raw
            .replacingOccurrences(of: "₦", with: "")
            .replacingOccurrences(of: "NGN", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, let value = Decimal(string: cleaned), value >= 0 else {
            return nil
        }
        return value
    }
}

enum QuantityFormat {
    /// Formats market quantities in practical Nigerian fractions (e.g., ½, 1½, 2).
    static func string(from value: Double) -> String {
        let rounded = (value * 2).rounded() / 2
        let whole = Int(rounded.rounded(.down))
        let frac = rounded - Double(whole)

        if abs(frac - 0.5) < 0.01 {
            return whole == 0 ? "½" : "\(whole)½"
        }
        if whole == 0 && value > 0 {
            return value <= 0.35 ? "⅓" : "½"
        }
        if abs(rounded - Double(whole)) < 0.01 {
            return "\(whole)"
        }
        return String(format: "%.1f", rounded)
    }

    /// Formats a scaled kitchen quantity neatly (e.g. 1, 1.5, 2, 0.25).
    static func cookingNumber(_ value: Double) -> String {
        if value <= 0 { return "0" }
        let roundedQuarter = (value * 4).rounded() / 4
        if abs(roundedQuarter - roundedQuarter.rounded()) < 0.01 {
            return "\(Int(roundedQuarter.rounded()))"
        }
        let whole = Int(roundedQuarter.rounded(.down))
        let rem = roundedQuarter - Double(whole)
        if abs(rem - 0.25) < 0.01 {
            return whole == 0 ? "¼" : "\(whole)¼"
        }
        if abs(rem - 0.5) < 0.01 {
            return whole == 0 ? "½" : "\(whole)½"
        }
        if abs(rem - 0.75) < 0.01 {
            return whole == 0 ? "¾" : "\(whole)¾"
        }
        return String(format: "%.1f", value)
    }
}

extension Decimal {
    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}

extension View {
    /// Live comma-formats whole Naira amounts while typing in a `TextField`.
    func nairaFormatted(_ text: Binding<String>) -> some View {
        self
            .keyboardType(.numberPad)
            .onChange(of: text.wrappedValue) { _, newValue in
                let formatted = NairaFormat.formatInput(newValue)
                if formatted != newValue {
                    text.wrappedValue = formatted
                }
            }
    }
}
