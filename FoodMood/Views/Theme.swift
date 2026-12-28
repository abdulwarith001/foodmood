import SwiftUI
import UIKit

/// Crisp monochrome ink design system inspired by Linear, Notion, and Cash App.
/// Color appears only for real warnings, destructive actions, and ON switches.
enum FoodMoodTheme {
    static let canvas = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.043, green: 0.043, blue: 0.051, alpha: 1.0) // #0B0B0D obsidian
            : UIColor(red: 0.980, green: 0.976, blue: 0.965, alpha: 1.0) // #FAF9F6 warm off-white
    })

    static let surface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.086, green: 0.086, blue: 0.098, alpha: 1.0) // #161619
            : UIColor.white
    })

    static let subtleSurface = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.122, green: 0.122, blue: 0.137, alpha: 1.0) // #1F1F23
            : UIColor(red: 0.945, green: 0.945, blue: 0.937, alpha: 1.0) // #F1F1EF
    })

    /// Primary ink accent (deep charcoal in light mode, crisp off-white in dark mode).
    static let ink = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.961, green: 0.957, blue: 0.953, alpha: 1.0) // #F5F4F3
            : UIColor(red: 0.078, green: 0.078, blue: 0.082, alpha: 1.0) // #141415
    })

    /// Foreground text placed ON TOP of a solid `ink` fill (guarantees crisp contrast in dark & light mode).
    static let inkOnAccent = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.055, green: 0.055, blue: 0.063, alpha: 1.0)
            : UIColor.white
    })

    static let hairline = Color(.separator).opacity(0.38)

    // Muted semantic signals used strictly for budget truth warnings.
    static let tightWarning = Color(red: 0.85, green: 0.56, blue: 0.18)
    static let shortfallAlert = Color(red: 0.82, green: 0.25, blue: 0.24)
    /// Crisp Apple-style sky blue for ON switches so white thumb knobs never blend into dark-mode white tint.
    static let toggleTint = Color(red: 0.227, green: 0.482, blue: 1.0) // #3A7BFF
    static let goodNeutral = ink

    /// Minimum fraction of catalog items that must be priced before creating a plan.
    static let minimumPriceReadinessRatio: Double = 0.80

    /// Key core staples shortcut list.
    static let keyStapleIDs: Set<String> = [
        "rice", "beans", "plantain", "eggs", "groundnut_oil", "palm_oil", "titus_fish", "yam", "bread", "garri"
    ]
}

struct HairlineDivider: View {
    var leadingInset: CGFloat = 0

    var body: some View {
        Rectangle()
            .fill(FoodMoodTheme.hairline)
            .frame(height: 0.5)
            .padding(.leading, leadingInset)
    }
}

/// Crisp monochrome primary pill button with guaranteed light/dark contrast.
struct PrimaryInkButton: View {
    let title: String
    var systemImage: String? = nil
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.subheadline.weight(.semibold))
                }
                Text(title)
                    .font(.headline.weight(.semibold))
            }
            .foregroundStyle(isDisabled ? Color.secondary : FoodMoodTheme.inkOnAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(isDisabled ? FoodMoodTheme.subtleSurface : FoodMoodTheme.ink)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
    }
}

/// Quiet circular checkmark modeled on modern minimalist task apps.
struct CircularCheck: View {
    let isChecked: Bool
    var tint: Color = FoodMoodTheme.ink

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(isChecked ? tint : Color(.tertiaryLabel), lineWidth: 1.5)
                .background(Circle().fill(isChecked ? tint : .clear))
                .frame(width: 23, height: 23)
            if isChecked {
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(tint == FoodMoodTheme.ink ? FoodMoodTheme.inkOnAccent : .white)
            }
        }
        .contentShape(Rectangle())
        .animation(.spring(response: 0.22, dampingFraction: 0.8), value: isChecked)
    }
}

struct SubtleTag: View {
    let text: String
    var tint: Color = .secondary

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(tint.opacity(0.12))
            .clipShape(Capsule())
    }
}
