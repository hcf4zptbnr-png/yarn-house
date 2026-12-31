import SwiftUI

struct ContentView: View {
    @StateObject private var progress = ProgressStore.shared
    @State private var playing: Level?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 14)], spacing: 14) {
                        ForEach(Levels.all) { level in
                            Button { playing = level } label: {
                                levelTile(level)
                            }
                            .disabled(level.index > progress.unlocked)
                        }
                    }
                    .padding(.horizontal)
                    Text("点毛线球抽走同色格子，露在外面的才能抽。\n槽位有限，别把自己卡住哦。无广告，不联网。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 24)
                }
            }
            .background(Color(red: 1.0, green: 0.97, blue: 0.92).ignoresSafeArea())
            .navigationTitle("毛线小屋")
            .fullScreenCover(item: $playing) { level in
                GameView(level: level) { playing = nil }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            HStack(spacing: -14) {
                ForEach(["R", "Y", "G", "B", "P"], id: \.self) { code in
                    YarnBallView(code: code, size: 54)
                }
            }
            Text("已完成 \(progress.completed.count) / \(Levels.all.count) 关")
                .font(.subheadline.bold())
                .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }

    private func levelTile(_ level: Level) -> some View {
        let locked = level.index > progress.unlocked
        let done = progress.completed.contains(level.index)
        return VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(locked ? Color.gray.opacity(0.15) : Color.white)
                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
                if locked {
                    Image(systemName: "lock.fill").foregroundStyle(.secondary)
                } else {
                    MiniPattern(level: level)
                        .padding(8)
                }
                if done {
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                                .background(Circle().fill(.white))
                        }
                        Spacer()
                    }
                    .padding(5)
                }
            }
            .aspectRatio(1, contentMode: .fit)
            Text("\(level.index + 1). \(level.name)")
                .font(.caption.bold())
                .foregroundStyle(locked ? .secondary : .primary)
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
            VStack(spacing: 0) {
                ForEach(Array(level.rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: 0) {
                        ForEach(Array(row.enumerated()), id: \.offset) { _, ch in
                            Rectangle()
                                .fill(ch == "." ? Color.clear : Palette.yarn(String(ch)).color)
                                .frame(width: size, height: size)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct YarnBallView: View {
    let code: String
    var size: CGFloat = 56
    var body: some View {
        ZStack {
            Circle().fill(Palette.yarn(code).color)
            ForEach(0..<5, id: \.self) { i in
                Ellipse()
                    .stroke(Color.black.opacity(0.18), lineWidth: 1.6)
                    .frame(width: size * 0.92, height: size * (0.35 + Double(i) * 0.15))
                    .rotationEffect(.degrees(Double(i) * 36))
            }
            Circle()
                .stroke(Color.black.opacity(0.12), lineWidth: 1)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.15), radius: 3, y: 2)
    }
}
