import XCTest

/// 보드 편집 UI 테스트 (iPad 시뮬레이터 기준).
///
/// 실행: xcodebuild test -project Scatter.xcodeproj -scheme Scatter \
///         -destination 'platform=iOS Simulator,name=iPad Air 11-inch (M3)'
final class BoardEditingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    // MARK: - 회귀 테스트: 노트 만든 뒤 빈 곳을 누르면 앱이 종료되던 버그

    @MainActor
    func test새_노트_버튼으로_만든_빈_노트_뒤_빈곳을_눌러도_앱이_살아있다() throws {
        let app = launchWithNewBoard()
        app.buttons["새 노트"].tap()
        XCTAssertTrue(editor(app).waitForExistence(timeout: 3))

        tapEmpty(app)

        XCTAssertEqual(app.state, .runningForeground, "앱이 종료되면 안 됨")
        XCTAssertFalse(editor(app).exists)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "note").count, 0)
    }

    @MainActor
    func test빈_노트를_만들고_빈곳을_누르면_노트가_사라지고_앱은_살아있다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.45))

        tapEmpty(app)

        XCTAssertFalse(editor(app).waitForExistence(timeout: 1), "편집이 끝나야 함")
        XCTAssertEqual(app.state, .runningForeground, "앱이 종료되면 안 됨")
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "note").count, 0, "빈 노트는 지워져야 함")
    }

    @MainActor
    func test글자를_쓴_노트는_빈곳을_눌러도_남는다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.45))
        editor(app).typeText("hello")

        tapEmpty(app)

        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertTrue(app.staticTexts["hello"].waitForExistence(timeout: 2), "쓴 글자가 노트로 남아야 함")
    }

    @MainActor
    func test노트를_연달아_만들어도_앞_노트가_보존된다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.25, dy: 0.4))
        editor(app).typeText("first")
        createNote(app, at: CGVector(dx: 0.6, dy: 0.6)) // 편집 중에 다른 곳 더블탭
        editor(app).typeText("second")
        tapEmpty(app)

        XCTAssertTrue(app.staticTexts["first"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["second"].exists)
        XCTAssertEqual(app.state, .runningForeground)
    }

    @MainActor
    func test노트를_다시_편집하고_빈곳을_누르면_수정이_반영된다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.45))
        editor(app).typeText("abc")
        tapEmpty(app)

        let note = app.staticTexts["abc"]
        XCTAssertTrue(note.waitForExistence(timeout: 2))
        note.doubleTap()
        XCTAssertTrue(editor(app).waitForExistence(timeout: 2))
        editor(app).typeText("def")
        tapEmpty(app)

        XCTAssertTrue(app.staticTexts["abcdef"].waitForExistence(timeout: 2))
    }

    @MainActor
    func test글자를_모두_지우면_노트가_삭제된다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.45))
        editor(app).typeText("x")
        tapEmpty(app)

        app.staticTexts["x"].doubleTap()
        XCTAssertTrue(editor(app).waitForExistence(timeout: 2))
        editor(app).typeText(XCUIKeyboardKey.delete.rawValue)
        tapEmpty(app)

        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertFalse(app.staticTexts["x"].waitForExistence(timeout: 1))
    }

    @MainActor
    func test노트를_끌어서_옮겨도_앱이_살아있다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.45))
        editor(app).typeText("drag me")
        tapEmpty(app)

        let note = app.staticTexts["drag me"]
        XCTAssertTrue(note.waitForExistence(timeout: 2))
        let start = note.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let end = canvas(app).coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.3))
        start.press(forDuration: 0.1, thenDragTo: end)

        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertTrue(app.staticTexts["drag me"].exists)
    }

    // MARK: - 도우미

    @MainActor
    private func launchWithNewBoard() -> XCUIApplication {
        let app = XCUIApplication()
        app.launch()

        // DocumentGroup 의 문서 선택 화면에서 새 문서 만들기 (시스템 언어에 따라 이름이 다름)
        let create = app.buttons
            .matching(NSPredicate(format: "label IN %@", ["Create Document", "문서 생성"]))
            .firstMatch
        let board = app.buttons["새 노트"]
        // 테스트가 문서를 빠르게 연달아 만들면 시스템 파일 관리자가 가끔
        // "문서를 가져올 수 없음" 알림을 띄운다 → 닫고 다시 시도
        for _ in 0..<3 where !board.exists {
            guard create.waitForExistence(timeout: 5) else { break }
            create.tap()
            if board.waitForExistence(timeout: 6) { break }
            let alert = app.alerts.firstMatch
            if alert.exists { alert.buttons.firstMatch.tap() }
        }
        // 보드 화면(툴바의 새 노트 버튼)이 뜰 때까지 대기
        XCTAssertTrue(board.waitForExistence(timeout: 5), "보드 화면이 열려야 함:\n\(app.debugDescription)")
        sleep(1) // 문서 화면 전환 애니메이션
        return app
    }

    @MainActor
    private func canvas(_ app: XCUIApplication) -> XCUIElement {
        app.windows.firstMatch
    }

    @MainActor
    private func editor(_ app: XCUIApplication) -> XCUIElement {
        // 화면에 글자 입력 칸은 편집 중인 노트 하나뿐이다
        app.textFields.firstMatch
    }

    @MainActor
    private func createNote(_ app: XCUIApplication, at offset: CGVector) {
        canvas(app).coordinate(withNormalizedOffset: offset).doubleTap()
        XCTAssertTrue(editor(app).waitForExistence(timeout: 3), "더블탭으로 편집기가 떠야 함")
        // 포커스가 들어갈 때까지 잠깐 대기
        let deadline = Date().addingTimeInterval(3)
        while !(editor(app).value(forKey: "hasKeyboardFocus") as? Bool ?? false), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
    }

    /// 노트가 없는 오른쪽 빈 곳을 한 번 누른다. (화면 아래 30%는 키보드가 가림)
    @MainActor
    private func tapEmpty(_ app: XCUIApplication) {
        canvas(app).coordinate(withNormalizedOffset: CGVector(dx: 0.88, dy: 0.25)).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
    }
}
