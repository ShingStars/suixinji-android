import SwiftUI

struct RecordsView: View {
    @State private var selected: RecordSection = .diary

    var body: some View {
        ScreenScaffold(
            eyebrow: "把日子写下来",
            title: "记录",
            tab: .records
        ) {
            HStack(spacing: 8) {
                SectionPill(title: "日记", isSelected: selected == .diary) {
                    selected = .diary
                }
                SectionPill(title: "习惯", isSelected: selected == .habit) {
                    selected = .habit
                }
                Spacer()
            }

            switch selected {
            case .diary:
                PlaceholderCard(
                    icon: "book.closed",
                    title: "还没有日记",
                    message: "写下今天的心情、片段和一张照片。"
                )
            case .habit:
                PlaceholderCard(
                    icon: "checkmark.seal",
                    title: "还没有习惯",
                    message: "从一个每天都能做到的小习惯开始。"
                )
            }
        }
    }
}

private enum RecordSection {
    case diary
    case habit
}

private struct SectionPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isSelected ? Theme.ink : Theme.secondary)
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background {
                    if isSelected {
                        Capsule(style: .continuous)
                            .fill(Theme.peach)
                    } else {
                        Capsule(style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("records.section.\(title)")
    }
}
