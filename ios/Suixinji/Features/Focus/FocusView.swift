import SwiftUI

struct FocusView: View {
    var body: some View {
        ScreenScaffold(
            eyebrow: "给自己一段专注时间",
            title: "专注",
            tab: .focus
        ) {
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .stroke(Theme.sageSoft, lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: 0.72)
                        .stroke(
                            Theme.sage,
                            style: StrokeStyle(lineWidth: 14, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 6) {
                        Text("25:00")
                            .font(.system(size: 42, weight: .light, design: .rounded))
                            .foregroundStyle(Theme.ink)
                        Text("准备开始")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.secondary)
                    }
                }
                .frame(width: 220, height: 220)

                Text("开始一段 25 分钟的专注")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text("下一步会接入计时、关联日程和统计。")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .cardStyle(padding: 24)

            PlaceholderCard(
                icon: "chart.bar",
                title: "专注统计",
                message: "完成的专注会以周为单位出现在这里。"
            )
        }
    }
}
