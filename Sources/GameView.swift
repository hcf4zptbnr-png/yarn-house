import SwiftUI

struct GameView: View {
    @StateObject private var game: GameViewModel
    let onClose: () -> Void

    init(level: Level, onClose: @escaping () -> Void) {
        _game = StateObject(wrappedValue: GameViewModel(level: level))
        self.onClose = onClose
    }

    var body: some View {
        VStack(spacing: 12) {
            topBar
            progressBar
            patternGrid
            if let message = game.message {
                Text(message)
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(Color(red: 0.72, green: 0.32, blue: 0.14))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(.white.opacity(0.8), in: Capsule())
                    .transition(.scale.combined(with: .opacity))
            }
            trayView
            yarnBalls
            toolsBar
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: game.message)
        .background(CozyBackground())
        .overlay { endOverlay }
    }

    private var topBar: some View {
        HStack {
            roundIconButton("xmark") { onClose() }
            Spacer()
            VStack(spacing: 2) {
                Text("第 \(game.level.index + 1) 关 · \(game.level.name)")
                    .font(.system(.headline, design: .rounded).weight(.heavy))
                    .foregroundStyle(Color(red: 0.42, green: 0.28, blue: 0.24))
                Text("步数 \(game.moves) · 还剩 \(game.remainingCount) 格")
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 18).padding(.vertical, 7)
            .background(.white.opacity(0.75), in: Capsule())
            .shadow(color: .pink.opacity(0.2), radius: 5, y: 2)
            Spacer()
            roundIconButton("arrow.counterclockwise") { game.start(game.level) }
        }
    }

    private func roundIconButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color(red: 0.55, green: 0.36, blue: 0.3))
                .frame(width: 42, height: 42)
                .background(.white.opacity(0.85), in: Circle())
                .shadow(color: .pink.opacity(0.25), radius: 5, y: 2)
        }
    }

    private var progressBar: some View {
        GeometryReader { geo in
            let fraction = Double(game.totalCount - game.remainingCount) / Double(max(1, game.totalCount))
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.7))
                Capsule()
                    .fill(LinearGradient(colors: [.pink, .orange, .yellow],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(14, geo.size.width * fraction))
                    .animation(.spring(response: 0.45, dampingFraction: 0.85), value: fraction)
            }
        }
        .frame(height: 14)
        .shadow(color: .pink.opacity(0.2), radius: 4, y: 2)
    }

    private var patternGrid: some View {
        GeometryReader { geo in
            let size = min((geo.size.width - 24) / CGFloat(game.cols),
                           (geo.size.height - 24) / CGFloat(game.rows))
            ZStack {
                ForEach(game.cells) { cell in
                    if cell.remaining {
                        cellView(cell, size: size)
                            .position(x: (CGFloat(cell.col) + 0.5) * size,
                                      y: (CGFloat(cell.row) + 0.5) * size)
                    }
                }
            }
            .frame(width: size * CGFloat(game.cols), height: size * CGFloat(game.rows))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxHeight: 400)
        .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 28))
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .strokeBorder(style: StrokeStyle(lineWidth: 2.5, dash: [8, 6]))
                .foregroundStyle(Color.pink.opacity(0.45))
                .padding(5)
        )
        .shadow(color: .pink.opacity(0.22), radius: 12, y: 5)
    }

    private func cellView(_ cell: Cell, size: CGFloat) -> some View {
        let removing = game.removingIDs.contains(cell.id)
        let hinted = game.hintCode == cell.code
        let yarn = Palette.yarn(cell.code)
        return ZStack {
            RoundedRectangle(cornerRadius: size * 0.3)
                .fill(yarn.gradient)
            // 毛线斜纹
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    Path { p in
                        let o = CGFloat(i) * size * 0.34 - size * 0.3
                        p.move(to: CGPoint(x: o, y: size))
                        p.addLine(to: CGPoint(x: o + size * 0.7, y: 0))
                    }
                    .stroke(yarn.dark.opacity(0.28), lineWidth: max(1, size * 0.055))
                    Path { p in
                        let o = CGFloat(i) * size * 0.34 - size * 0.14
                        p.move(to: CGPoint(x: o, y: size))
                        p.addLine(to: CGPoint(x: o + size * 0.7, y: 0))
                    }
                    .stroke(yarn.light.opacity(0.5), lineWidth: max(0.8, size * 0.04))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: size * 0.3))
            // 顶部高光
            RoundedRectangle(cornerRadius: size * 0.3)
                .fill(LinearGradient(colors: [.white.opacity(0.38), .clear],
                                     startPoint: .top, endPoint: .center))
            if hinted {
                RoundedRectangle(cornerRadius: size * 0.3)
                    .stroke(.white, lineWidth: 2.5)
                    .shadow(color: .orange, radius: 4)
            }
        }
        .frame(width: size - 2, height: size - 2)
        .shadow(color: yarn.dark.opacity(0.35), radius: 1.5, y: 1.5)
        .scaleEffect(removing ? 0.1 : 1)
        .rotationEffect(.degrees(removing ? 40 : 0))
        .offset(y: removing ? -size * 0.9 : 0)
        .opacity(removing ? 0 : 1)
        .animation(.spring(response: 0.32, dampingFraction: 0.72), value: removing)
    }

    private var trayView: some View {
        VStack(spacing: 6) {
            Text("🧺 槽位 \(game.tray.count)/\(game.slots)")
                .font(.system(.caption, design: .rounded).weight(.heavy))
                .foregroundStyle(Color(red: 0.55, green: 0.38, blue: 0.32))
            HStack(spacing: 10) {
                ForEach(0..<game.slots, id: \.self) { i in
                    ZStack {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(i < game.tray.count
                                  ? Palette.yarn(game.tray[i]).pale
                                  : Color.white.opacity(0.65))
                            .overlay(RoundedRectangle(cornerRadius: 18)
                                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                                .foregroundStyle(Color.pink.opacity(0.5)))
                            .shadow(color: .pink.opacity(0.15), radius: 4, y: 2)
                        if i < game.tray.count {
                            YarnBallView(code: game.tray[i], size: 42)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .frame(width: 58, height: 58)
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: game.tray)
            .offset(x: game.shakeTray ? 7 : 0)
            .animation(.default.repeatCount(3, autoreverses: true).speed(6), value: game.shakeTray)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(.white.opacity(0.45), in: RoundedRectangle(cornerRadius: 24))
    }

    private var yarnBalls: some View {
        HStack(spacing: 16) {
            ForEach(game.level.colorCodes, id: \.self) { code in
                let left = game.remaining(of: code)
                Button { game.pull(code) } label: {
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            YarnBallView(code: code, size: 62)
                                .overlay {
                                    if game.hintCode == code {
                                        Circle().stroke(.orange, lineWidth: 3.5)
                                            .frame(width: 70, height: 70)
                                            .shadow(color: .orange.opacity(0.6), radius: 6)
                                    }
                                }
                                .saturation(left == 0 ? 0.15 : 1)
                                .opacity(left == 0 ? 0.45 : 1)
                            if left > 0 {
                                Text("\(left)")
                                    .font(.system(.caption2, design: .rounded).weight(.heavy))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 7).padding(.vertical, 2)
                                    .background(Palette.yarn(code).dark, in: Capsule())
                                    .offset(x: 8, y: -4)
                            } else {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.white, .green)
                                    .offset(x: 6, y: -4)
                            }
                        }
                        Text(left == 0 ? "完成 ✓" : Palette.yarn(code).name)
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(left == 0 ? .green : Color(red: 0.5, green: 0.36, blue: 0.3))
                    }
                }
                .buttonStyle(.plain)
                .disabled(left == 0 || game.isAnimating || game.status != .playing)
            }
        }
        .padding(.vertical, 2)
    }

    private var toolsBar: some View {
        HStack(spacing: 12) {
            toolButton("加槽位", icon: "plus.square.on.square", colors: [.purple, .pink]) { game.addSlot() }
            toolButton("撤销", icon: "arrow.uturn.backward", colors: [.blue, .cyan]) { game.undo() }
                .disabled(!game.canUndo)
                .opacity(game.canUndo ? 1 : 0.45)
            toolButton("提示", icon: "lightbulb.fill", colors: [.orange, .yellow]) { game.hint() }
        }
    }

    private func toolButton(_ title: String, icon: String, colors: [Color],
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(.subheadline, design: .rounded).weight(.heavy))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.5), lineWidth: 1.5))
                .shadow(color: colors[0].opacity(0.45), radius: 7, y: 4)
        }
    }

    @ViewBuilder
    private var endOverlay: some View {
        if game.status != .playing {
            ZStack {
                Color.black.opacity(0.32).ignoresSafeArea()
                if game.status == .won { ConfettiView() }
                VStack(spacing: 14) {
                    if game.status == .won {
                        HStack(spacing: 8) {
                            ForEach(0..<3, id: \.self) { i in
                                Image(systemName: "star.fill")
                                    .font(.system(size: i == 1 ? 52 : 38))
                                    .foregroundStyle(LinearGradient(colors: [.yellow, .orange],
                                                                    startPoint: .top, endPoint: .bottom))
                                    .shadow(color: .orange.opacity(0.6), radius: 6, y: 3)
                                    .offset(y: i == 1 ? -8 : 4)
                            }
                        }
                    } else {
                        Text("🧶").font(.system(size: 48))
                    }
                    Text(game.status == .won ? "太棒了，抽完啦！" : "哎呀，卡住了")
                        .font(.system(.title, design: .rounded).weight(.heavy))
                        .foregroundStyle(Color(red: 0.42, green: 0.28, blue: 0.24))
                    Text(game.status == .won
                         ? "第 \(game.level.index + 1) 关完成，只用了 \(game.moves) 步 🎉"
                         : "槽位里的颜色都抽不动了，换个顺序试试")
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    if game.status == .won, game.level.index + 1 < Levels.all.count {
                        bigButton("下一关 ▶", colors: [.pink, .orange]) {
                            game.start(Levels.all[game.level.index + 1])
                        }
                    }
                    if game.status == .failed {
                        bigButton("加个槽位继续", colors: [.pink, .orange]) {
                            game.status = .playing
                            game.addSlot()
                        }
                    }
                    bigButton(game.status == .won ? "再玩一次" : "重开本关", colors: [.purple, .blue]) {
                        game.start(game.level)
                    }
                    Button("回关卡列表") { onClose() }
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(.secondary)
                }
                .padding(28)
                .background(
                    RoundedRectangle(cornerRadius: 30)
                        .fill(LinearGradient(colors: [.white, Color(red: 1, green: 0.95, blue: 0.92)],
                                             startPoint: .top, endPoint: .bottom))
                        .shadow(color: .black.opacity(0.25), radius: 24, y: 10)
                )
                .overlay(RoundedRectangle(cornerRadius: 30)
                    .strokeBorder(style: StrokeStyle(lineWidth: 2.5, dash: [8, 6]))
                    .foregroundStyle(Color.pink.opacity(0.5)).padding(6))
                .padding(30)
                .transition(.scale(scale: 0.7).combined(with: .opacity))
            }
            .animation(.spring(response: 0.45, dampingFraction: 0.75), value: game.status)
        }
    }

    private func bigButton(_ title: String, colors: [Color], action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(.headline, design: .rounded).weight(.heavy))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing),
                            in: RoundedRectangle(cornerRadius: 20))
                .shadow(color: colors[0].opacity(0.5), radius: 8, y: 4)
        }
    }
}

/// 过关彩带：彩色小片 + 星星从顶部飘落旋转
struct ConfettiView: View {
    @State private var fall = false
    private let colors: [Color] = [.pink, .orange, .yellow, .green, .cyan, .purple, .red]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<70, id: \.self) { i in
                    let seed = Double((i * 37) % 100) / 100.0
                    let seed2 = Double((i * 53) % 100) / 100.0
                    Group {
                        if i % 5 == 0 {
                            Image(systemName: "star.fill")
                                .font(.system(size: 12 + seed * 12))
                                .foregroundStyle(colors[i % colors.count])
                        } else if i % 3 == 0 {
                            Circle().fill(colors[i % colors.count])
                                .frame(width: 8 + seed * 7, height: 8 + seed * 7)
                        } else {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(colors[i % colors.count])
                                .frame(width: 7 + seed * 6, height: 12 + seed2 * 10)
                        }
                    }
                    .rotationEffect(.degrees(fall ? 360 + seed * 540 : seed * 180))
                    .position(x: seed * geo.size.width + (fall ? (seed2 - 0.5) * 90 : 0),
                              y: fall ? geo.size.height + 40 : -40 - seed2 * 220)
                    .opacity(fall ? 0.95 : 1)
                    .animation(.easeIn(duration: 2.4 + seed * 1.4).delay(seed2 * 0.5), value: fall)
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear { fall = true }
    }
}
