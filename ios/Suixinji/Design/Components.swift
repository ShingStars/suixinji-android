import SwiftUI

struct ScreenScaffold<Content: View>: View {
    let eyebrow: String
    let title: String
    let tab: AppTab
    private let content: Content

    init(eyebrow: String, title: String, tab: AppTab, @ViewBuilder content: () -> Content) {
        self.eyebrow = eyebrow
        self.title = title
        self.tab = tab
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(eyebrow)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.sage)
                    Text(title)
                        .font(.system(size: 34, weight: .bold, design: .serif))
                        .foregroundStyle(Theme.ink)
                        .accessibilityIdentifier("screen.\(tab.rawValue).title")
                }

                content
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 28)
            .frame(maxWidth: 680, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(Theme.paper)
    }
}

struct SectionTitle: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 20, weight: .bold, design: .serif))
                .foregroundStyle(Theme.ink)
            Spacer()
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondary)
            }
        }
    }
}

struct PlaceholderCard: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .medium))
                .foregroundStyle(Theme.sage)
                .frame(width: 54, height: 54)
                .background(
                    Theme.sageSoft.opacity(0.7),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
            Text(title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.ink)
            Text(message)
                .font(.system(size: 14))
                .foregroundStyle(Theme.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .cardStyle(padding: 24)
    }
}

struct QuickActionButton: View {
    let icon: String
    let title: String
    let identifier: String
    let action: () -> Void

    init(icon: String, title: String, identifier: String, action: @escaping () -> Void) {
        self.icon = icon
        self.title = title
        self.identifier = identifier
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(Theme.sageDark)
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.ink)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Theme.line.opacity(0.7), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

struct SearchBarPlaceholder: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.secondary)
            Text("搜索日程或课程")
                .font(.system(size: 15))
                .foregroundStyle(Theme.secondary)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line.opacity(0.8), lineWidth: 1)
        )
    }
}
