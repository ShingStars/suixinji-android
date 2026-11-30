import SwiftUI
import SuixinjiCore

func agendaColor(_ index: Int) -> Color {
    let colors: [Color] = [
        Theme.sage,
        Theme.peachDeep,
        Color.blue.opacity(0.65),
        Color.purple.opacity(0.55),
        Color.red.opacity(0.55)
    ]
    return colors[abs(index) % colors.count]
}

struct AgendaRow: View {
    let item: AgendaItem
    let onToggle: () -> Void
    var onEdit: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(agendaColor(item.color))
                .frame(width: 5, height: 42)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.ink)
                    .strikethrough(item.complete, color: Theme.secondary)
                    .lineLimit(1)
                Text("\(item.timeLabel)\(item.subtitle.isEmpty ? "" : " · \(item.subtitle)")")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
            }

            Spacer()

            if item.kind == "course" {
                Image(systemName: "graduationcap")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.sage)
            }

            Button(action: onToggle) {
                Image(systemName: item.complete ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 23, weight: .regular))
                    .foregroundStyle(item.complete ? Theme.sage : Theme.secondary.opacity(0.55))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("agenda.toggle.\(item.id)")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line.opacity(0.7), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture { onEdit?() }
        .contextMenu {
            if let onEdit {
                Button("编辑", action: onEdit)
            }
        }
    }
}
