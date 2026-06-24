import SwiftUI

struct ContentView: View {
    @StateObject private var game = TetrisGame()

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.07, green: 0.09, blue: 0.13), Color(red: 0.04, green: 0.07, blue: 0.10)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                header

                HStack(alignment: .top, spacing: 14) {
                    BoardView(game: game)
                        .frame(maxWidth: 340)

                    SidePanel(game: game)
                        .frame(width: 92)
                }

                controls
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 22)
        }
        .onReceive(Timer.publish(every: game.tickInterval, on: .main, in: .common).autoconnect()) { _ in
            game.tick()
        }
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    handleSwipe(value.translation)
                }
        )
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Tetris")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                Text(game.isGameOver ? "Game Over" : game.isPaused ? "Paused" : "Level \(game.level)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(game.score)")
                    .font(.title2.monospacedDigit().weight(.bold))
                Text("\(game.lines) lines")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(.white)
    }

    private var controls: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ControlButton(title: "Left", systemImage: "arrow.left") { _ = game.move(dx: -1, dy: 0) }
                ControlButton(title: "Rotate", systemImage: "rotate.right") { game.rotate() }
                ControlButton(title: "Right", systemImage: "arrow.right") { _ = game.move(dx: 1, dy: 0) }
            }

            HStack(spacing: 12) {
                ControlButton(title: "Down", systemImage: "arrow.down") { _ = game.move(dx: 0, dy: 1) }
                ControlButton(title: "Drop", systemImage: "arrow.down.to.line") { game.hardDrop() }
                ControlButton(title: game.isGameOver ? "New" : game.isPaused ? "Play" : "Pause", systemImage: game.isGameOver ? "play.fill" : game.isPaused ? "play.fill" : "pause.fill") {
                    if game.isGameOver {
                        game.reset()
                    } else {
                        game.isPaused.toggle()
                    }
                }
            }
        }
    }

    private func handleSwipe(_ translation: CGSize) {
        guard abs(translation.width) > abs(translation.height) else {
            if translation.height > 0 {
                _ = game.move(dx: 0, dy: 1)
            } else {
                game.rotate()
            }
            return
        }
        _ = game.move(dx: translation.width > 0 ? 1 : -1, dy: 0)
    }
}

struct BoardView: View {
    @ObservedObject var game: TetrisGame

    var body: some View {
        GeometryReader { proxy in
            let cellSize = min(proxy.size.width / CGFloat(TetrisGame.width), proxy.size.height / CGFloat(TetrisGame.height))

            VStack(spacing: 2) {
                ForEach(0..<TetrisGame.height, id: \.self) { y in
                    HStack(spacing: 2) {
                        ForEach(0..<TetrisGame.width, id: \.self) { x in
                            CellView(shape: game.cell(at: GridPoint(x: x, y: y)))
                                .frame(width: cellSize, height: cellSize)
                        }
                    }
                }
            }
            .padding(6)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.16), lineWidth: 1))
            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
        .aspectRatio(CGFloat(TetrisGame.width) / CGFloat(TetrisGame.height), contentMode: .fit)
        .accessibilityLabel("Tetris board")
    }
}

struct SidePanel: View {
    @ObservedObject var game: TetrisGame

    var body: some View {
        VStack(spacing: 14) {
            Text("Next")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white.opacity(0.72))

            MiniPiece(shape: game.nextShape)
                .frame(width: 74, height: 74)

            StatTile(label: "Score", value: "\(game.score)")
            StatTile(label: "Level", value: "\(game.level)")
            StatTile(label: "Lines", value: "\(game.lines)")

            Spacer(minLength: 0)
        }
    }
}

struct CellView: View {
    let shape: Tetromino?

    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(shape?.color ?? Color.white.opacity(0.07))
            .overlay {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.white.opacity(shape == nil ? 0.04 : 0.30), lineWidth: 1)
            }
            .shadow(color: shape == nil ? .clear : (shape?.color ?? .clear).opacity(0.45), radius: 3, y: 1)
    }
}

struct MiniPiece: View {
    let shape: Tetromino

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height) / 4
            let cells = normalizedCells

            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white.opacity(0.08))

                ForEach(cells, id: \.self) { cell in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(shape.color)
                        .frame(width: size - 3, height: size - 3)
                        .position(
                            x: CGFloat(cell.x + 1) * size + size / 2,
                            y: CGFloat(cell.y + 1) * size + size / 2
                        )
                }
            }
        }
    }

    private var normalizedCells: [GridPoint] {
        let minX = shape.cells.map(\.x).min() ?? 0
        let minY = shape.cells.map(\.y).min() ?? 0
        return shape.cells.map { GridPoint(x: $0.x - minX, y: $0.y - minY) }
    }
}

struct StatTile: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.headline.monospacedDigit().weight(.bold))
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct ControlButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.callout.weight(.bold))
                .labelStyle(.iconOnly)
                .frame(width: 72, height: 48)
        }
        .buttonStyle(.borderedProminent)
        .tint(Color(red: 0.18, green: 0.47, blue: 0.86))
        .accessibilityLabel(title)
    }
}

#Preview {
    ContentView()
}
