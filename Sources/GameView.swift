import SwiftUI

struct GameView: View {
    @StateObject private var game: GameViewModel
    let onClose: () -> Void

    init(level: Level, onClose: @escaping () -> Void) {
        _game = StateObject(wrappedValue: GameViewModel(level: level))
        self.onClose = onClose
    }

    var body: some View {
        VStack(spacing: 14) {
            topBar
            progressBar
            patternGrid
            if let message = game.message {
                Text(message)
                    .font(.subheadline.bold())
                    .foregroundStyle(Color(red: 0.75, green: 0.35, blue: 0.15))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            trayView
            yarnBalls
            toolsBar
        }
        .padding()
        .background(Color(red: 1.0, green: 0.97, blue: 0.92).ignoresSafeArea())
        .overlay { endOverlay }
    }

    private var topBar: some View {
        HStack {
            Button { onClose() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(spacing: 0) {
                Text("第 \(game.level.index + 1) 关 · \(game.level.name)")
                    .font(.headline)
                Text("步数 \(game.moves) · 剩 \(game.remainingCount) 格")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button { game.start(game.level) } label: {
                Image(systemName: "arrow.counterclockwise.circle.fill")
                    .font(.title2).foregroundStyle(.secondary)
            }
        }
    }

    private var progressBar: some View {
        ProgressView(value: Double(game.totalCount - game.remainingCount),
                     total: Double(max(1, game.totalCount)))
            .tint(.pink)
    }

    private var patternGrid: some View {
        GeometryReader { geo in
            let size = min(geo.size.width / CGFloat(game.cols),
                           geo.size.height / CGFloat(game.rows))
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
        .frame(maxHeight: 380)
    }

    private func cellView(_ cell: Cell, size: CGFloat) -> some View {
        let removing = game.removingIDs.contains(cell.id)
        let hinted = game.hintCode == cell.code
        return ZStack {
            RoundedRectangle(cornerRadius: size * 0.22)
                .fill(Palette.yarn(cell.code).color)
            // 毛线纹路
            Path { path in
                path.move(to: CGPoint(x: 2, y: size - 2))
                path.addLine(to: CGPoint(x: size - 2, y: 2))
            }
            .stroke(Color.black.opacity(0.15), lineWidth: 1.2)
            if hinted {
                RoundedRectangle(cornerRadius: size * 0.22)
                    .stroke(Color.white, lineWidth: 2)
            }
        }
        .frame(width: size - 1.5, height: size - 1.5)
        .scaleEffect(removing ? 0.2 : 1)
        .opacity(removing ? 0 : 1)
        .animation(.easeIn(duration: 0.18), value: removing)
    }

    private var trayView: some View {
        VStack(spacing: 4) {
            Text("槽位 \(game.tray.count)/\(game.slots)")
                .font(.caption.bold()).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                ForEach(0..<game.slots, id: \.self) { i in
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color.white.opacity(0.7))
                            .overlay(RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                                .foregroundStyle(.secondary.opacity(0.5)))
                        if i < game.tray.count {
                            YarnBallView(code: game.tray[i], size: 38)
                        }
                    }
                    .frame(width: 52, height: 52)
                }
            }
            .offset(x: game.shakeTray ? 6 : 0)
            .animation(.default.repeatCount(3, autoreverses: true).speed(6), value: game.shakeTray)
        }
    }

    private var yarnBalls: some View {
        HStack(spacing: 14) {
            ForEach(game.level.colorCodes, id: \.self) { code in
                let left = game.remaining(of: code)
                Button { game.pull(code) } label: {
                    VStack(spacing: 3) {
                        YarnBallView(code: code, size: 56)
                            .overlay {
                                if game.hintCode == code {
                                    Circle().stroke(Color.orange, lineWidth: 3)
                                        .frame(width: 62, height: 62)
                                }
                            }
                            .opacity(left == 0 ? 0.25 : 1)
                        Text(left == 0 ? "完成" : "剩 \(left)")
                            .font(.caption2.bold())
                            .foregroundStyle(.secondary)
                    }
                }
                .disabled(left == 0 || game.isAnimating || game.status != .playing)
            }
        }
        .padding(.vertical, 4)
    }

    private var toolsBar: some View {
        HStack(spacing: 12) {
            toolButton("加槽位", icon: "plus.square.on.square") { game.addSlot() }
            toolButton("撤销", icon: "arrow.uturn.backward") { game.undo() }
                .disabled(!game.canUndo)
            toolButton("提示", icon: "lightbulb.fill") { game.hint() }
        }
    }

    private func toolButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                .shadow(color: .black.opacity(0.06), radius: 3, y: 2)
        }
        .foregroundStyle(.primary)
    }

    @ViewBuilder
    private var endOverlay: some View {
        if game.status != .playing {
            ZStack {
                Color.black.opacity(0.35).ignoresSafeArea()
                VStack(spacing: 16) {
                    Text(game.status == .won ? "太棒了，抽完啦！" : "卡住了")
                        .font(.title.bold())
                    Text(game.status == .won
                         ? "第 \(game.level.index + 1) 关完成，用了 \(game.moves) 步"
                         : "槽位里的颜色都抽不动了，换个顺序试试")
                        .foregroundStyle(.secondary)
                    if game.status == .won, game.level.index + 1 < Levels.all.count {
                        Button("下一关") {
                            game.start(Levels.all[game.level.index + 1])
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.pink)
                    }
                    Button(game.status == .won ? "再玩一次" : "重开本关") {
                        game.start(game.level)
                    }
                    .buttonStyle(.bordered)
                    if game.status == .failed {
                        Button("加个槽位继续") {
                            game.status = .playing
                            game.addSlot()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.pink)
                    }
                    Button("回关卡列表") { onClose() }
                        .foregroundStyle(.secondary)
                }
                .padding(28)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 24))
                .padding(32)
            }
        }
    }
}
