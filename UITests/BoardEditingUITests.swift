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
        createNote(app, at: CGVector(dx: 0.3, dy: 0.3))

        tapEmpty(app)

        XCTAssertFalse(editor(app).waitForExistence(timeout: 1), "편집이 끝나야 함")
        XCTAssertEqual(app.state, .runningForeground, "앱이 종료되면 안 됨")
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "note").count, 0, "빈 노트는 지워져야 함")
    }

    @MainActor
    func test글자를_쓴_노트는_빈곳을_눌러도_남는다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.3))
        editor(app).typeText("hello")

        tapEmpty(app)

        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertTrue(app.staticTexts["hello"].waitForExistence(timeout: 2), "쓴 글자가 노트로 남아야 함")
    }

    @MainActor
    func test노트를_연달아_만들어도_앞_노트가_보존된다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.2, dy: 0.3))
        editor(app).typeText("first")
        createNote(app, at: CGVector(dx: 0.6, dy: 0.22)) // 편집 중에 다른 곳 더블탭
        editor(app).typeText("second")
        tapEmpty(app)

        XCTAssertTrue(app.staticTexts["first"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["second"].exists)
        XCTAssertEqual(app.state, .runningForeground)
    }

    @MainActor
    func test노트를_다시_편집하고_빈곳을_누르면_수정이_반영된다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.3))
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
        createNote(app, at: CGVector(dx: 0.3, dy: 0.3))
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
        createNote(app, at: CGVector(dx: 0.3, dy: 0.3))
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

    // MARK: - M2 나머지: 복제 · 사각형 선택 · 핸들

    @MainActor
    func test편집_메뉴로_복제하면_노트가_하나_더_생긴다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.3))
        editor(app).typeText("dup")
        tapEmpty(app)

        app.staticTexts["dup"].tap() // 선택
        app.descendants(matching: .any)["menu.edit"].firstMatch.tap()
        app.buttons["복제"].tap()

        XCTAssertEqual(app.staticTexts.matching(identifier: "dup").count, 2)
        XCTAssertEqual(app.state, .runningForeground)
    }

    @MainActor
    func test선택_모드로_여러_노트를_골라_삭제한다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.3))
        editor(app).typeText("one")
        createNote(app, at: CGVector(dx: 0.55, dy: 0.22))
        editor(app).typeText("two")
        tapEmpty(app)

        app.descendants(matching: .any)["bar.selectMode"].firstMatch.tap()
        let start = canvas(app).coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.15))
        let end = canvas(app).coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.42))
        start.press(forDuration: 0.05, thenDragTo: end)
        app.buttons["삭제"].tap()

        XCTAssertFalse(app.staticTexts["one"].waitForExistence(timeout: 1))
        XCTAssertFalse(app.staticTexts["two"].exists)
        XCTAssertEqual(app.state, .runningForeground)
    }

    @MainActor
    func test너비_핸들을_끌면_노트가_넓어진다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.3))
        editor(app).typeText("wide")
        tapEmpty(app)

        let note = app.staticTexts["wide"]
        note.tap()
        let handle = app.descendants(matching: .any)["handle.resize"].firstMatch
        XCTAssertTrue(handle.waitForExistence(timeout: 2), "선택하면 너비 핸들이 보여야 함")
        let before = app.descendants(matching: .any).matching(identifier: "note").firstMatch.frame.width

        let h = handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        h.press(forDuration: 0.05, thenDragTo: h.withOffset(CGVector(dx: 120, dy: 0)))

        let after = app.descendants(matching: .any).matching(identifier: "note").firstMatch.frame.width
        XCTAssertGreaterThan(after, before + 60, "너비가 늘어야 함 (\(before) → \(after))")
    }

    @MainActor
    func test연결_핸들로_다른_노트에_이어도_앱이_살아있다() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.2, dy: 0.3))
        editor(app).typeText("from")
        createNote(app, at: CGVector(dx: 0.6, dy: 0.22))
        editor(app).typeText("to")
        tapEmpty(app)

        app.staticTexts["from"].tap()
        let handle = app.descendants(matching: .any)["handle.link"].firstMatch
        XCTAssertTrue(handle.waitForExistence(timeout: 2), "선택하면 연결 핸들이 보여야 함")
        handle.press(forDuration: 0.05, thenDragTo: app.staticTexts["to"])

        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertTrue(app.staticTexts["from"].exists && app.staticTexts["to"].exists, "노트가 움직이지 않아야 함")
    }

    // MARK: - M3: iPad 터치 · 동작 바 · 키보드

    @MainActor
    func test빈곳을_길게_누르면_새_노트가_생긴다() throws {
        let app = launchWithNewBoard()
        canvas(app).coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.25)).press(forDuration: 0.9)
        XCTAssertTrue(editor(app).waitForExistence(timeout: 3), "길게 누르면 편집기가 떠야 함")
        editor(app).typeText("long")
        tapEmpty(app)

        XCTAssertTrue(app.staticTexts["long"].waitForExistence(timeout: 2))
    }

    @MainActor
    func test동작_바로_실행_취소와_다시_실행() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.3))
        editor(app).typeText("undo me")
        tapEmpty(app)
        XCTAssertTrue(app.staticTexts["undo me"].waitForExistence(timeout: 2))

        app.buttons["bar.undo"].tap()
        XCTAssertFalse(app.staticTexts["undo me"].waitForExistence(timeout: 1), "실행 취소하면 노트가 사라져야 함")

        app.buttons["bar.redo"].tap()
        XCTAssertTrue(app.staticTexts["undo me"].waitForExistence(timeout: 2), "다시 실행하면 노트가 돌아와야 함")
    }

    @MainActor
    func test동작_바_새_노트_버튼() throws {
        let app = launchWithNewBoard()
        app.buttons["bar.newNote"].tap()
        XCTAssertTrue(editor(app).waitForExistence(timeout: 3))
        editor(app).typeText("bar")
        tapEmpty(app)
        XCTAssertTrue(app.staticTexts["bar"].waitForExistence(timeout: 2))
    }

    @MainActor
    func test하드웨어_키보드_단축키_복제와_화살표_이동() throws {
        // 실기기 iPad(26.4)에서 XCUITest 의 typeKey 가 앱 메뉴 단축키까지 전달되지 않았다.
        // 실제 하드웨어 키보드로 손 확인이 필요하므로, 실패해도 전체 결과를 깨지 않게 표시만 한다.
        XCTExpectFailure("자동 테스트 키 입력이 메뉴 단축키에 전달되지 않음 — 실제 키보드로 확인 필요", strict: false)
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.3))
        editor(app).typeText("key")
        tapEmpty(app)
        app.staticTexts["key"].tap()

        let notes = app.descendants(matching: .any).matching(identifier: "note")
        let x0 = notes.firstMatch.frame.minX
        app.typeKey(.rightArrow, modifierFlags: .shift)
        app.typeKey(.rightArrow, modifierFlags: .shift)
        let x1 = notes.firstMatch.frame.minX
        let moved = x1 > x0 + 10

        app.typeKey("d", modifierFlags: .command)
        let duplicated = app.staticTexts.matching(identifier: "key").count == 2

        XCTAssertTrue(moved && duplicated, "⇧→ 이동: \(moved) (\(x0) → \(x1)), ⌘D 복제: \(duplicated)")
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
        // 편집 중인 노트의 입력 칸 (UITextView, 식별자 note.editor)
        app.descendants(matching: .any).matching(identifier: "note.editor").firstMatch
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

    /// 노트가 없는 오른쪽 위 빈 곳을 한 번 누른다.
    /// (가로 화면에서는 아래 절반을 키보드가 가리므로 테스트 탭은 모두 화면 위쪽에서 한다)
    @MainActor
    private func tapEmpty(_ app: XCUIApplication) {
        canvas(app).coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.16)).tap()
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
    }
}
