import SwiftUI
import UIKit

enum Theme {
    static let paper = adaptive(
        light: UIColor(red: 0.969, green: 0.961, blue: 0.937, alpha: 1),
        dark: UIColor(red: 0.106, green: 0.118, blue: 0.106, alpha: 1)
    )
    static let card = adaptive(
        light: .white,
        dark: UIColor(red: 0.149, green: 0.165, blue: 0.149, alpha: 1)
    )
    static let sage = adaptive(
        light: UIColor(red: 0.373, green: 0.490, blue: 0.388, alpha: 1),
        dark: UIColor(red: 0.549, green: 0.686, blue: 0.569, alpha: 1)
    )
    static let sageDark = adaptive(
        light: UIColor(red: 0.298, green: 0.400, blue: 0.318, alpha: 1),
        dark: UIColor(red: 0.667, green: 0.800, blue: 0.682, alpha: 1)
    )
    static let sageSoft = adaptive(
        light: UIColor(red: 0.867, green: 0.906, blue: 0.855, alpha: 1),
        dark: UIColor(red: 0.180, green: 0.235, blue: 0.184, alpha: 1)
    )
    static let ink = adaptive(
        light: UIColor(red: 0.180, green: 0.216, blue: 0.192, alpha: 1),
        dark: UIColor(red: 0.929, green: 0.933, blue: 0.906, alpha: 1)
    )
    static let secondary = adaptive(
        light: UIColor(red: 0.420, green: 0.455, blue: 0.427, alpha: 1),
        dark: UIColor(red: 0.647, green: 0.682, blue: 0.647, alpha: 1)
    )
    static let line = adaptive(
        light: UIColor(red: 0.902, green: 0.886, blue: 0.847, alpha: 1),
        dark: UIColor(red: 0.235, green: 0.259, blue: 0.231, alpha: 1)
    )
    static let peach = adaptive(
        light: UIColor(red: 0.949, green: 0.910, blue: 0.855, alpha: 1),
        dark: UIColor(red: 0.235, green: 0.208, blue: 0.169, alpha: 1)
    )
    static let peachDeep = adaptive(
        light: UIColor(red: 0.850, green: 0.760, blue: 0.650, alpha: 1),
        dark: UIColor(red: 0.780, green: 0.635, blue: 0.494, alpha: 1)
    )

    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }
}

extension View {
    func cardStyle(padding: CGFloat = 18) -> some View {
        self
            .padding(padding)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Theme.line.opacity(0.7), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.03), radius: 12, x: 0, y: 6)
    }
}
