import XCTest
@testable import TetrisSwiftUI

final class TetrisSwiftUITests: XCTestCase {
    func testMovingPieceLeftChangesOrigin() {
        let game = TetrisGame()
        let start = game.piece.origin.x

        XCTAssertTrue(game.move(dx: -1, dy: 0))

        XCTAssertEqual(game.piece.origin.x, start - 1)
    }

    func testResetClearsScoreAndGameOverState() {
        let game = TetrisGame()

        game.hardDrop()
        game.reset()

        XCTAssertEqual(game.score, 0)
        XCTAssertEqual(game.lines, 0)
        XCTAssertFalse(game.isGameOver)
    }
}
