import SwiftUI

/// 温暖的毛线小屋背景：奶油渐变 + 柔和色晕 + 缝线圆点
struct CozyBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 1.0, green: 0.93, blue: 0.85),
                                    Color(red: 1.0, green: 0.88, blue: 0.90),
                                    Color(red: 0.92, green: 0.90, blue: 1.0)],
                           startPoint: .top, endPoint: .bottom)
            Circle().fill(Color.pink.opacity(0.20)).frame(width: 280).blur(radius: 60)
                .offset(x: -150, y: -320)
            Circle().fill(Color.orange.opacity(0.18)).frame(width: 240).blur(radius: 55)
                .offset(x: 170, y: -120)
            Circle().fill(Color.cyan.opacity(0.16)).frame(width: 300).blur(radius: 65)
                .offset(x: -140, y: 330)
            Circle().fill(Color.yellow.opacity(0.20)).frame(width: 220).blur(radius: 50)
                .offset(x: 180, y: 420)
        }
        .ignoresSafeArea()
    }
}

struct ContentView: View {
    @StateObject private var progress = ProgressStore.shared
    @State private var playing: Level?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 16)], spacing: 16) {
                        ForEach(Levels.all) { level in
                            Button { playing = level } label: { levelTile(level) }
                                .buttonStyle(.plain)
                                .disabled(level.index > progress.unlocked)
                        }
                    }
                    .padding(.horizontal, 18)
                    Text("🧶 点毛线球抽走同色格子，露在外面的才能抽\n槽位有限，别把自己卡住哦 · 无广告，不联网")
                        .font(.system(.footnote, design: .rounded).weight(.medium))
                        .foregroundStyle(Color(red: 0.55, green: 0.38, blue: 0.32))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 28)
                }
            }
            .background(CozyBackground())
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(item: $playing) { level in
                GameView(level: level) { playing = nil }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                HStack(spacing: -16) {
                    ForEach(Array(["R", "Y", "G", "B", "P"].enumerated()), id: \.offset) { i, code in
                        YarnBallView(code: code, size: 58)
                            .offset(y: sin(t * 2.2 + Double(i) * 0.9) * 5)
                            .rotationEffect(.degrees(sin(t * 1.6 + Double(i)) * 6))
                    }
                }
            }
            .frame(height: 74)
            Text("毛线小屋")
                .font(.system(size: 40, weight: .heavy, design: .rounded))
                .foregroundStyle(LinearGradient(colors: [.pink, .orange, .purple],
                                                startPoint: .leading, endPoint: .trailing))
                .shadow(color: .white.opacity(0.9), radius: 0, y: 2)
            HStack(spacing: 6) {
                Image(systemName: "star.fill").foregroundStyle(.orange)
                Text("已完成 \(progress.completed.count) / \(Levels.all.count) 关")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(Color(red: 0.5, green: 0.33, blue: 0.28))
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background(.white.opacity(0.75), in: Capsule())
            .shadow(color: .pink.opacity(0.25), radius: 6, y: 3)
        }
        .padding(.top, 14)
    }

    private func tileColors(_ level: Level) -> [Color] {
        let hues: [[Color]] = [
            [.pink, .orange], [.purple, .pink], [.blue, .cyan], [.green, .mint],
            [.orange, .yellow], [.indigo, .purple], [.teal, .green], [.red, .pink]
        ]
        return hues[level.index % hues.count]
    }

    private func levelTile(_ level: Level) -> some View {
        let locked = level.index > progress.unlocked
        let done = progress.completed.contains(level.index)
        return VStack(spacing: 5) {
            ZStack {
                RoundedRectangle(cornerRadius: 22)
                    .fill(locked
                          ? AnyShapeStyle(Color.gray.opacity(0.22))
                          : AnyShapeStyle(LinearGradient(colors: tileColors(level),
                                                         startPoint: .topLeading, endPoint: .bottomTrailing)))
                    .shadow(color: locked ? .clear : tileColors(level)[0].opacity(0.45), radius: 7, y: 4)
                RoundedRectangle(cornerRadius: 22)
                    .strokeBorder(.white.opacity(0.65), lineWidth: 2)
                if locked {
                    VStack(spacing: 4) {
                        Image(systemName: "lock.fill").font(.title3)
                        Text("未解锁").font(.system(.caption2, design: .rounded).weight(.bold))
                    }
                    .foregroundStyle(.white.opacity(0.9))
                } else {
                    MiniPattern(level: level)
                        .padding(10)
                        .background(.white.opacity(0.88), in: RoundedRectangle(cornerRadius: 16))
                        .padding(7)
                }
                VStack {
                    HStack {
                        Text("\(level.index + 1)")
                            .font(.system(.caption, design: .rounded).weight(.heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(.black.opacity(0.22), in: Capsule())
                        Spacer()
                        if done {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.white, .green)
                                .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                        }
                    }
                    Spacer()
                }
                .padding(7)
            }
            .aspectRatio(1, contentMode: .fit)
            HStack(spacing: 2) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: done ? "star.fill" : "star")
                        .font(.caption2)
                        .foregroundStyle(done ? .orange : Color.gray.opacity(0.45))
                }
            }
            Text(level.name)
                .font(.system(.caption, design: .rounded).weight(.bold))
                .foregroundStyle(locked ? .secondary : Color(red: 0.42, green: 0.28, blue: 0.24))
                .lineLimit(1)
        }
    }
}

struct MiniPattern: View {
    let level: Level
    var body: some View {
        GeometryReader { geo in
            let cols = level.rows.map(\.count).max() ?? 12
            let rows = level.rows.count
            let size = min(geo.size.width / CGFloat(cols), geo.size.height / CGFloat(rows))
            VStack(spacing: 0.5) {
                ForEach(Array(level.rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: 0.5) {
                        ForEach(Array(row.enumerated()), id: \.offset) { _, ch in
                            RoundedRectangle(cornerRadius: size * 0.3)
                                .fill(ch == "." ? Color.clear : Palette.yarn(String(ch)).color)
                                .frame(width: size - 0.5, height: size - 0.5)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// 毛线球：径向渐变球体 + 多层缠绕弧线 + 高光 + 线头
struct YarnBallView: View {
    let code: String
    var size: CGFloat = 56
    var body: some View {
        let yarn = Palette.yarn(code)
        ZStack {
            // 线头
            Path { p in
                p.move(to: CGPoint(x: size * 0.78, y: size * 0.82))
                p.addQuadCurve(to: CGPoint(x: size * 1.12, y: size * 1.08),
                               control: CGPoint(x: size * 1.05, y: size * 0.78))
            }
            .stroke(yarn.dark, style: StrokeStyle(lineWidth: max(1.6, size * 0.045), lineCap: .round))
            Circle()
                .fill(RadialGradient(colors: [yarn.light, yarn.color, yarn.dark],
                                     center: UnitPoint(x: 0.35, y: 0.3),
                                     startRadius: size * 0.05, endRadius: size * 0.62))
            // 缠绕纹理
            ForEach(0..<7, id: \.self) { i in
                Ellipse()
                    .stroke(yarn.dark.opacity(0.35), lineWidth: max(1.1, size * 0.028))
                    .frame(width: size * 0.94, height: size * (0.28 + Double(i) * 0.11))
                    .rotationEffect(.degrees(Double(i) * 26 - 40))
            }
            ForEach(0..<4, id: \.self) { i in
                Ellipse()
                    .stroke(yarn.light.opacity(0.55), lineWidth: max(0.9, size * 0.02))
                    .frame(width: size * 0.9, height: size * (0.34 + Double(i) * 0.16))
                    .rotationEffect(.degrees(Double(i) * 44 + 12))
            }
            Circle().stroke(yarn.dark.opacity(0.25), lineWidth: 1)
            // 高光
            Ellipse()
                .fill(.white.opacity(0.55))
                .frame(width: size * 0.34, height: size * 0.2)
                .blur(radius: size * 0.05)
                .offset(x: -size * 0.18, y: -size * 0.24)
                .rotationEffect(.degrees(-30))
        }
        .frame(width: size, height: size)
        .shadow(color: yarn.dark.opacity(0.45), radius: size * 0.09, y: size * 0.07)
    }
}
