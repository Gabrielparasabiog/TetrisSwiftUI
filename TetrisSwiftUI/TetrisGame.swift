import Foundation
import SwiftUI

enum Tetromino: CaseIterable {
    case i, o, t, s, z, j, l

    var color: Color {
        switch self {
        case .i: return .cyan
        case .o: return .yellow
        case .t: return .purple
        case .s: return .green
        case .z: return .red
        case .j: return .blue
        case .l: return .orange
        }
    }

    var cells: [GridPoint] {
        switch self {
        case .i: return [GridPoint(x: -1, y: 0), GridPoint(x: 0, y: 0), GridPoint(x: 1, y: 0), GridPoint(x: 2, y: 0)]
        case .o: return [GridPoint(x: 0, y: 0), GridPoint(x: 1, y: 0), GridPoint(x: 0, y: 1), GridPoint(x: 1, y: 1)]
        case .t: return [GridPoint(x: -1, y: 0), GridPoint(x: 0, y: 0), GridPoint(x: 1, y: 0), GridPoint(x: 0, y: 1)]
        case .s: return [GridPoint(x: 0, y: 0), GridPoint(x: 1, y: 0), GridPoint(x: -1, y: 1), GridPoint(x: 0, y: 1)]
        case .z: return [GridPoint(x: -1, y: 0), GridPoint(x: 0, y: 0), GridPoint(x: 0, y: 1), GridPoint(x: 1, y: 1)]
        case .j: return [GridPoint(x: -1, y: 0), GridPoint(x: 0, y: 0), GridPoint(x: 1, y: 0), GridPoint(x: -1, y: 1)]
        case .l: return [GridPoint(x: -1, y: 0), GridPoint(x: 0, y: 0), GridPoint(x: 1, y: 0), GridPoint(x: 1, y: 1)]
        }
    }
}

struct GridPoint: Hashable {
    var x: Int
    var y: Int
}

struct FallingPiece {
    var shape: Tetromino
    var origin: GridPoint
    var rotation: Int

    var cells: [GridPoint] {
        shape.cells.map { cell in
            var point = cell
            for _ in 0..<rotation {
                point = GridPoint(x: point.y, y: -point.x)
            }
            return GridPoint(x: origin.x + point.x, y: origin.y + point.y)
        }
    }
}

final class TetrisGame: ObservableObject {
    static let width = 10
    static let height = 20

    @Published private(set) var board: [[Tetromino?]]
    @Published private(set) var piece: FallingPiece
    @Published private(set) var nextShape: Tetromino
    @Published private(set) var score = 0
    @Published private(set) var lines = 0
    @Published private(set) var level = 1
    @Published private(set) var isGameOver = false
    @Published var isPaused = false

    private var bag: [Tetromino] = []

    init() {
        board = Array(repeating: Array(repeating: nil, count: Self.width), count: Self.height)
        nextShape = Tetromino.allCases.randomElement() ?? .t
        piece = FallingPiece(shape: Tetromino.allCases.randomElement() ?? .i, origin: GridPoint(x: 4, y: 0), rotation: 0)
        spawnPiece()
    }

    var tickInterval: TimeInterval {
        max(0.12, 0.58 - Double(level - 1) * 0.045)
    }

    func reset() {
        board = Array(repeating: Array(repeating: nil, count: Self.width), count: Self.height)
        score = 0
        lines = 0
        level = 1
        isPaused = false
        isGameOver = false
        bag.removeAll()
        nextShape = drawShape()
        spawnPiece()
    }

    func tick() {
        guard !isPaused, !isGameOver else { return }
        if !move(dx: 0, dy: 1) {
            lockPiece()
        }
    }

    @discardableResult
    func move(dx: Int, dy: Int) -> Bool {
        let candidate = FallingPiece(
            shape: piece.shape,
            origin: GridPoint(x: piece.origin.x + dx, y: piece.origin.y + dy),
            rotation: piece.rotation
        )

        guard isValid(candidate) else { return false }
        piece = candidate
        return true
    }

    func rotate() {
        guard piece.shape != .o else { return }

        let candidate = FallingPiece(
            shape: piece.shape,
            origin: piece.origin,
            rotation: (piece.rotation + 1) % 4
        )

        for kick in [0, -1, 1, -2, 2] {
            let kicked = FallingPiece(
                shape: candidate.shape,
                origin: GridPoint(x: candidate.origin.x + kick, y: candidate.origin.y),
                rotation: candidate.rotation
            )
            if isValid(kicked) {
                piece = kicked
                return
            }
        }
    }

    func hardDrop() {
        guard !isPaused, !isGameOver else { return }
        while move(dx: 0, dy: 1) {}
        lockPiece()
    }

    func cell(at point: GridPoint) -> Tetromino? {
        if piece.cells.contains(point) {
            return piece.shape
        }
        guard point.y >= 0, point.y < Self.height, point.x >= 0, point.x < Self.width else {
            return nil
        }
        return board[point.y][point.x]
    }

    private func spawnPiece() {
        piece = FallingPiece(shape: nextShape, origin: GridPoint(x: 4, y: 0), rotation: 0)
        nextShape = drawShape()
        isGameOver = !isValid(piece)
    }

    private func drawShape() -> Tetromino {
        if bag.isEmpty {
            bag = Tetromino.allCases.shuffled()
        }
        return bag.removeLast()
    }

    private func isValid(_ candidate: FallingPiece) -> Bool {
        candidate.cells.allSatisfy { cell in
            guard cell.x >= 0, cell.x < Self.width, cell.y < Self.height else { return false }
            return cell.y < 0 || board[cell.y][cell.x] == nil
        }
    }

    private func lockPiece() {
        for cell in piece.cells where cell.y >= 0 && cell.y < Self.height {
            board[cell.y][cell.x] = piece.shape
        }
        clearLines()
        spawnPiece()
    }

    private func clearLines() {
        let remainingRows = board.filter { row in
            row.contains { $0 == nil }
        }
        let cleared = Self.height - remainingRows.count

        guard cleared > 0 else { return }

        let emptyRows = Array(repeating: Array(repeating: Optional<Tetromino>.none, count: Self.width), count: cleared)
        board = emptyRows + remainingRows
        lines += cleared
        level = lines / 10 + 1
        score += [0, 100, 300, 500, 800][cleared] * level
    }
}
