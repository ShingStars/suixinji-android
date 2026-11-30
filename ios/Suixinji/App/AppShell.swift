import SwiftUI
import SuixinjiCore

enum AppTab: String, CaseIterable, Identifiable {
    case today
    case calendar
    case records
    case focus
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "今天"
        case .calendar: return "日历"
        case .records: return "记录"
        case .focus: return "专注"
        case .profile: return "我的"
        }
    }

    var symbol: String {
        switch self {
        case .today: return "sun.max"
        case .calendar: return "calendar"
        case .records: return "book.closed"
        case .focus: return "hourglass"
        case .profile: return "person"
        }
    }
}

struct AppShell: View {
    @EnvironmentObject private var store: AppStore
    @State private var selection: AppTab = .today

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            content
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomBar(selection: $selection)
        }
        .alert("提示", isPresented: errorBinding) {
            Button("好", role: .cancel) { store.clearError() }
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.clearError() } }
        )
    }

    @ViewBuilder
    private var content: some View {
        switch selection {
        case .today:
            TodayView(onOpenFocus: { selection = .focus })
        case .calendar:
            CalendarView()
        case .records:
            RecordsView()
        case .focus:
            FocusView()
        case .profile:
            ProfileView()
        }
    }
}

struct BottomBar: View {
    @Binding var selection: AppTab

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Theme.line)
                .frame(height: 0.5)

            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in
                    Button {
                        selection = tab
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tab.symbol)
                                .font(.system(size: 20, weight: .medium))
                            Text(tab.title)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(selection == tab ? Theme.sageDark : Theme.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background {
                            if selection == tab {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Theme.sageSoft)
                                    .padding(.horizontal, 10)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("tab.\(tab.rawValue)")
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 8)
            .padding(.bottom, 4)
        }
        .background(Theme.paper.opacity(0.98))
    }
}
