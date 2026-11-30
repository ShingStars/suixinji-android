import SwiftUI

enum Theme {
    static let paper = Color(red: 0.969, green: 0.961, blue: 0.937)
    static let card = Color.white
    static let sage = Color(red: 0.373, green: 0.490, blue: 0.388)
    static let sageDark = Color(red: 0.298, green: 0.400, blue: 0.318)
    static let sageSoft = Color(red: 0.867, green: 0.906, blue: 0.855)
    static let ink = Color(red: 0.180, green: 0.216, blue: 0.192)
    static let secondary = Color(red: 0.420, green: 0.455, blue: 0.427)
    static let line = Color(red: 0.902, green: 0.886, blue: 0.847)
    static let peach = Color(red: 0.949, green: 0.910, blue: 0.855)
    static let peachDeep = Color(red: 0.850, green: 0.760, blue: 0.650)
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
