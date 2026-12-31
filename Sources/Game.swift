import SwiftUI

struct Cell: Identifiable, Hashable {
    let row: Int
    let col: Int
    let code: String
    var remaining = true
    var id: String { "\(row)-\(col)" }
}

enum GameStatus { case playing, won, failed }

@MainActor
final class GameViewModel: ObservableObject {
    @Published var level: Level
    @Published var cells: [Cell] = []
    @Published var tray: [String] = []          // 正在抽的颜色，占槽位
    @Published var slots: Int = 3
    @Published var moves = 0
    @Published var status: GameStatus = .playing
    @Published var hintCode: String?
    @Published var message: String?
    @Published var removingIDs: Set<String> = []
    @Published var isAnimating = false
    @Published var shakeTray = false

    private struct Snapshot {
        var remainingIDs: Set<String>
        var tray: [String]
        var slots: Int
        var moves: Int
    }
    private var history: [Snapshot] = []
    var canUndo: Bool { !history.isEmpty && !isAnimating }

    init(level: Level) {
        self.level = level
        start(level)
    }

    func start(_ newLevel: Level) {
        level = newLevel
        cells = newLevel.rows.enumerated().flatMap { r, row in
            row.enumerated().compactMap { c, ch in
                ch == "." ? nil : Cell(row: r, col: c, code: String(ch))
            }
        }
        tray = []
        slots = newLevel.slots
        moves = 0
        status = .playing
        hintCode = nil
        message = nil
        removingIDs = []
        history = []
    }

    var rows: Int { level.rows.count }
    var cols: Int { level.rows.map(\.count).max() ?? 12 }
    var remainingCount: Int { cells.filter(\.remaining).count }
    var totalCount: Int { cells.count }

    func remaining(of code: String) -> Int {
        cells.filter { $0.remaining && $0.code == code }.count
    }

    /// 露在外面的格子才能抽：挨着空格或图案边缘
    func exposedCells(of code: String) -> [Cell] {
        let occupied = Set(cells.filter(\.remaining).map { "\($0.row),\($0.col)" })
        return cells.filter { cell in
            guard cell.remaining, cell.code == code else { return false }
            let neighbors = [(cell.row - 1, cell.col), (cell.row + 1, cell.col),
                             (cell.row, cell.col - 1), (cell.row, cell.col + 1)]
            return neighbors.contains { !occupied.contains("\($0.0),\($0.1)") }
        }
    }

    func pull(_ code: String) {
        guard status == .playing, !isAnimating else { return }
        let exposed = exposedCells(of: code)
        guard !exposed.isEmpty else {
            message = "\(Palette.yarn(code).name)被压住了，先抽它周围的颜色"
            return
        }
        if !tray.contains(code) && tray.count >= slots {
            message = "槽位满了！先把槽位里的颜色抽完，或用「加槽位」"
            shakeTray = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.shakeTray = false }
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            return
        }
        history.append(Snapshot(
            remainingIDs: Set(cells.filter(\.remaining).map(\.id)),
            tray: tray, slots: slots, moves: moves))
        if !tray.contains(code) { tray.append(code) }
        hintCode = nil
        message = nil
        moves += 1
        isAnimating = true
        UIImpactFeedbackGenerator(style: .light).impactOccurred()

        Task {
            var pulled = 0
            while pulled < level.pullChunk {
                let next = exposedCells(of: code)
                guard let cell = next.first else { break }
                removingIDs.insert(cell.id)
                try? await Task.sleep(nanoseconds: 70_000_000)
                if let i = cells.firstIndex(where: { $0.id == cell.id }) {
                    cells[i].remaining = false
                }
                removingIDs.remove(cell.id)
                pulled += 1
            }
            if remaining(of: code) == 0 {
                tray.removeAll { $0 == code }
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
            isAnimating = false
            checkEnd()
        }
    }

    private func checkEnd() {
        if remainingCount == 0 {
            status = .won
            ProgressStore.shared.complete(level.index)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            return
        }
        // 槽位满，且槽位里的颜色都抽不动 = 卡死
        if tray.count >= slots,
           tray.allSatisfy({ exposedCells(of: $0).isEmpty }) {
            status = .failed
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }

    func undo() {
        guard canUndo, let snap = history.popLast() else { return }
        for i in cells.indices {
            cells[i].remaining = snap.remainingIDs.contains(cells[i].id)
        }
        tray = snap.tray
        slots = snap.slots
        moves = snap.moves
        status = .playing
        message = nil
        hintCode = nil
    }

    func addSlot() {
        guard status == .playing else { return }
        history.append(Snapshot(
            remainingIDs: Set(cells.filter(\.remaining).map(\.id)),
            tray: tray, slots: slots, moves: moves))
        slots += 1
        message = "槽位 +1，现在 \(slots) 个"
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func hint() {
        guard status == .playing else { return }
        // 优先：能抽完的颜色；其次露得最多的；槽位满时只看槽位里的
        let candidates = tray.count >= slots ? tray : level.colorCodes.filter { remaining(of: $0) > 0 }
        let scored = candidates.map { code -> (String, Int) in
            let exposed = exposedCells(of: code).count
            let finishBonus = remaining(of: code) <= level.pullChunk && exposed > 0 ? 100 : 0
            return (code, exposed + finishBonus)
        }.filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }
        if let best = scored.first {
            hintCode = best.0
            message = "试试抽\(Palette.yarn(best.0).name)的毛线球"
        } else {
            message = "没有能抽的颜色了，用「加槽位」或「撤销」吧"
        }
    }
}

final class ProgressStore: ObservableObject {
    static let shared = ProgressStore()
    @Published var unlocked: Int {
        didSet { UserDefaults.standard.set(unlocked, forKey: "yarn.unlocked") }
    }
    @Published var completed: Set<Int> {
        didSet { UserDefaults.standard.set(Array(completed), forKey: "yarn.completed") }
    }
    private init() {
        unlocked = max(0, UserDefaults.standard.integer(forKey: "yarn.unlocked"))
        completed = Set(UserDefaults.standard.array(forKey: "yarn.completed") as? [Int] ?? [])
    }
    func complete(_ index: Int) {
        completed.insert(index)
        unlocked = max(unlocked, min(index + 1, Levels.all.count - 1))
    }
}
