import SwiftUI
import UIKit
import SuixinjiCore

private enum RecordSection {
    case diary
    case habit
}

private enum RecordsSheet: Identifiable {
    case diary(Diary?)
    case habit(Habit?)

    var id: String {
        switch self {
        case .diary(let diary): return "diary-\(diary?.id ?? "new")"
        case .habit(let habit): return "habit-\(habit?.id ?? "new")"
        }
    }
}

struct RecordsView: View {
    @EnvironmentObject private var store: AppStore

    @State private var selected: RecordSection = .diary
    @State private var sheet: RecordsSheet?
    @State private var query = ""

    private var diaries: [Diary] {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.data.diaries
            .filter {
                keyword.isEmpty
                    || $0.title.localizedCaseInsensitiveContains(keyword)
                    || $0.body.localizedCaseInsensitiveContains(keyword)
                    || $0.tags.localizedCaseInsensitiveContains(keyword)
                    || $0.mood.localizedCaseInsensitiveContains(keyword)
            }
            .sorted {
                if $0.date != $1.date { return $0.date > $1.date }
                return $0.updatedAt > $1.updatedAt
            }
    }

    private var habits: [Habit] {
        store.data.habits.sorted { $0.createdDate < $1.createdDate }
    }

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

                Button {
                    sheet = selected == .diary ? .diary(nil) : .habit(nil)
                } label: {
                    Label(selected == .diary ? "写日记" : "新习惯", systemImage: "plus")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.sageDark)
                }
            }

            if selected == .diary {
                RecordsSearchField(text: $query)
                diarySection
            } else {
                habitSection
            }
        }
        .sheet(item: $sheet) { route in
            switch route {
            case .diary(let diary):
                DiaryEditorView(diary: diary, date: .today())
            case .habit(let habit):
                HabitEditorView(habit: habit)
            }
        }
    }

    private var diarySection: some View {
        VStack(spacing: 10) {
            if diaries.isEmpty {
                PlaceholderCard(
                    icon: "book.closed",
                    title: query.isEmpty ? "还没有日记" : "没有找到",
                    message: query.isEmpty
                        ? "写下今天的心情、片段和一张照片。"
                        : "换一个关键词试试。"
                )
            } else {
                ForEach(diaries) { diary in
                    DiaryCard(diary: diary) {
                        sheet = .diary(diary)
                    }
                    .contextMenu {
                        Button("编辑") { sheet = .diary(diary) }
                        Button("删除", role: .destructive) {
                            store.deleteDiary(diary)
                        }
                    }
                }
            }
        }
    }

    private var habitSection: some View {
        VStack(spacing: 10) {
            if habits.isEmpty {
                PlaceholderCard(
                    icon: "checkmark.seal",
                    title: "还没有习惯",
                    message: "从一个每天都能做到的小习惯开始。"
                )
            } else {
                ForEach(habits) { habit in
                    HabitRecordCard(
                        habit: habit,
                        done: Rules.done(habit, on: .today(), logs: store.data.habitLogs),
                        week: Rules.weekCount(habit, on: .today(), logs: store.data.habitLogs),
                        streak: Rules.streak(habit, logs: store.data.habitLogs),
                        onToggle: { store.toggleHabit(habit, on: .today()) }
                    )
                    .contextMenu {
                        Button("编辑") { sheet = .habit(habit) }
                        Button("删除", role: .destructive) {
                            store.deleteHabit(habit)
                        }
                    }
                }
            }
        }
    }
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
                        Capsule(style: .continuous).fill(Theme.peach)
                    } else {
                        Capsule(style: .continuous).stroke(Theme.line, lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("records.section.\(title)")
    }
}

private struct RecordsSearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.secondary)
            TextField("搜索日记", text: $text)
                .font(.system(size: 15))
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line.opacity(0.8), lineWidth: 1)
        )
    }
}

private struct DiaryCard: View {
    @EnvironmentObject private var store: AppStore

    let diary: Diary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(diary.date)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.secondary)
                    MoodBadge(mood: diary.mood)
                    Spacer()
                }

                if !diary.title.isEmpty {
                    Text(diary.title)
                        .font(.system(size: 17, weight: .semibold, design: .serif))
                        .foregroundStyle(Theme.ink)
                }

                Text(diary.body)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.ink.opacity(0.82))
                    .lineLimit(4)
                    .multilineTextAlignment(.leading)

                if let name = diary.images.first,
                   let data = store.imageData(for: name),
                   let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 150)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                if !diary.tags.isEmpty {
                    Text(diary.tags.split(separator: ",").map { "#\($0.trimmingCharacters(in: .whitespaces))" }.joined(separator: "  "))
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sage)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
        .buttonStyle(.plain)
    }
}

private struct MoodBadge: View {
    let mood: String

    var body: some View {
        Text(mood)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(Theme.sageDark)
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .background(Theme.sageSoft.opacity(0.8), in: Capsule())
    }
}

private struct HabitRecordCard: View {
    let habit: Habit
    let done: Bool
    let week: Int
    let streak: Int
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 13) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 28))
                    .foregroundStyle(done ? Theme.sage : Theme.secondary.opacity(0.5))

                VStack(alignment: .leading, spacing: 4) {
                    Text(habit.title)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.ink)
                    Text("本周 \(week) 天 · 连续 \(streak) 天")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary)
                }

                Spacer()

                Text(done ? "已打卡" : "待打卡")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(done ? Theme.sageDark : Theme.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
        .buttonStyle(.plain)
    }
}
