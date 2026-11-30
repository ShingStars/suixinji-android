import SwiftUI
import SuixinjiCore

struct FocusView: View {
    @EnvironmentObject private var store: AppStore

    @State private var selectedMode = "专注"
    @State private var showSettings = false

    private var setting: Settings { store.data.settings }

    var body: some View {
        ScreenScaffold(
            eyebrow: "给自己一段专注时间",
            title: "专注",
            tab: .focus
        ) {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                timerCard
            }

            stats
            recentSessions
        }
        .sheet(isPresented: $showSettings) {
            FocusSettingsView()
        }
    }

    private var timerCard: some View {
        let timer = store.data.activeTimer
        let total = timer?.duration ?? duration(for: selectedMode) * 60
        let remaining = timer.map { Rules.remaining($0, elapsed: store.elapsedMillis) } ?? total
        let progress = total > 0
            ? min(1, max(0, 1 - Double(remaining) / Double(total)))
            : 0
        let mode = timer?.mode ?? selectedMode

        return VStack(spacing: 18) {
            if timer == nil {
                Picker("模式", selection: $selectedMode) {
                    Text("专注").tag("专注")
                    Text("短休息").tag("短休息")
                    Text("长休息").tag("长休息")
                }
                .pickerStyle(.segmented)
            } else {
                Text(mode)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.sageDark)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                    .background(Theme.sageSoft, in: Capsule())
            }

            ZStack {
                Circle()
                    .stroke(Theme.sageSoft, lineWidth: 14)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        Theme.sage,
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 6) {
                    Text(formatted(remaining))
                        .font(.system(size: 42, weight: .light, design: .rounded))
                        .foregroundStyle(Theme.ink)
                        .monospacedDigit()
                    Text(timer == nil ? "准备开始" : (timer?.running == true ? "专注中" : "已暂停"))
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.secondary)
                }
            }
            .frame(width: 220, height: 220)

            Text(timer?.title ?? "开始一段 \(duration(for: selectedMode)) 分钟的\(selectedMode)")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)

            controls(timer: timer, total: total, remaining: remaining)

            if timer == nil {
                Text("完成的专注会记录在今天和下方统计里。")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .cardStyle(padding: 24)
    }

    @ViewBuilder
    private func controls(timer: ActiveTimer?, total: Int, remaining: Int) -> some View {
        if let timer {
            HStack(spacing: 12) {
                if timer.running {
                    Button {
                        store.pauseTimer()
                    } label: {
                        Label("暂停", systemImage: "pause.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                } else {
                    Button {
                        store.resumeTimer()
                    } label: {
                        Label("继续", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }

                Button {
                    store.finishTimer(status: remaining == 0 ? "完整" : "提前结束")
                } label: {
                    Text("完成")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButtonStyle())
            }

            Button("放弃这次计时", role: .destructive) {
                store.cancelTimer()
            }
            .font(.system(size: 12))
        } else {
            Button {
                store.startTimer(mode: selectedMode, minutes: duration(for: selectedMode))
            } label: {
                Label("开始\(selectedMode)", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())

            Button("调整时长") { showSettings = true }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.sageDark)
        }
    }

    private var stats: some View {
        let todaySeconds = store.focusSeconds(on: .today(), mode: "专注")
        let weekSeconds = store.data.sessions
            .filter { session in
                guard let date = Day(iso: session.date) else { return false }
                return date >= Day.today().startOfWeek() && session.mode == "专注"
            }
            .reduce(0) { $0 + $1.seconds }

        return VStack(alignment: .leading, spacing: 14) {
            SectionTitle(title: "专注统计", subtitle: "今天 / 本周")
            HStack(spacing: 12) {
                StatTile(value: "\(todaySeconds / 60)", unit: "分钟", label: "今天")
                StatTile(value: "\(weekSeconds / 60)", unit: "分钟", label: "本周")
                StatTile(
                    value: "\(store.data.sessions.filter { $0.date == Day.today().iso }.count)",
                    unit: "次",
                    label: "今日次数"
                )
            }
            WeekBars()
        }
    }

    private var recentSessions: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "最近专注")
            let recent = store.data.sessions
                .sorted { $0.startedAt > $1.startedAt }
                .prefix(6)
            if recent.isEmpty {
                Text("还没有专注记录，从上面的开始按钮试试。")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondary)
                    .cardStyle()
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ForEach(Array(recent)) { session in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(session.title)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.ink)
                            Text("\(session.date) · \(session.mode) · \(session.status)")
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.secondary)
                        }
                        Spacer()
                        Text("\(session.seconds / 60) 分钟")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.sageDark)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(
                        Theme.card,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                }
            }
        }
    }

    private func duration(for mode: String) -> Int {
        switch mode {
        case "短休息": return setting.shortMinutes
        case "长休息": return setting.longMinutes
        default: return setting.focusMinutes
        }
    }

    private func formatted(_ seconds: Int) -> String {
        String(format: "%02d:%02d", max(0, seconds) / 60, max(0, seconds) % 60)
    }
}

private struct StatTile: View {
    let value: String
    let unit: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 25, weight: .semibold, design: .serif))
                    .foregroundStyle(Theme.ink)
                Text(unit)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.secondary)
            }
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(Theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct WeekBars: View {
    @EnvironmentObject private var store: AppStore

    private var days: [Day] {
        let start = Day.today().startOfWeek()
        return (0..<7).map { start.adding(days: $0) }
    }

    private var values: [Int] {
        days.map { store.focusSeconds(on: $0, mode: "专注") }
    }

    var body: some View {
        let maxValue = max(1, values.max() ?? 1)
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                VStack(spacing: 5) {
                    Spacer(minLength: 0)
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(day.isToday ? Theme.sage : Theme.sageSoft)
                        .frame(
                            height: max(
                                4,
                                52 * CGFloat(values[index]) / CGFloat(maxValue)
                            )
                        )
                    Text(day.weekdayName)
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 78)
    }
}

struct FocusSettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var focusMinutes: Int
    @State private var shortMinutes: Int
    @State private var longMinutes: Int
    @State private var rounds: Int

    init() {
        let settings = Settings()
        _focusMinutes = State(initialValue: settings.focusMinutes)
        _shortMinutes = State(initialValue: settings.shortMinutes)
        _longMinutes = State(initialValue: settings.longMinutes)
        _rounds = State(initialValue: settings.rounds)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("时长") {
                    Stepper("专注 \(focusMinutes) 分钟", value: $focusMinutes, in: 5...120)
                    Stepper("短休息 \(shortMinutes) 分钟", value: $shortMinutes, in: 1...30)
                    Stepper("长休息 \(longMinutes) 分钟", value: $longMinutes, in: 1...60)
                    Stepper("每轮次数 \(rounds) 次", value: $rounds, in: 1...12)
                }
            }
            .navigationTitle("专注设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                }
            }
            .onAppear {
                focusMinutes = store.data.settings.focusMinutes
                shortMinutes = store.data.settings.shortMinutes
                longMinutes = store.data.settings.longMinutes
                rounds = store.data.settings.rounds
            }
        }
    }

    private func save() {
        var settings = store.data.settings
        settings.focusMinutes = focusMinutes
        settings.shortMinutes = shortMinutes
        settings.longMinutes = longMinutes
        settings.rounds = rounds
        store.updateSettings(settings)
        dismiss()
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.vertical, 13)
            .background(
                Theme.sage.opacity(configuration.isPressed ? 0.8 : 1),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Theme.sageDark)
            .padding(.vertical, 13)
            .background(
                Theme.sageSoft.opacity(configuration.isPressed ? 0.6 : 0.9),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
    }
}
