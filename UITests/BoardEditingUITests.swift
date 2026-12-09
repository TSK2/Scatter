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

    // MARK: - M4: 스타일 · 정렬 · 배경 영역 · 검색 · 내보내기

    @MainActor
    private func makeNotes(_ app: XCUIApplication, _ items: [(String, CGVector)]) {
        for (text, at) in items {
            createNote(app, at: at)
            editor(app).typeText(text)
        }
        tapEmpty(app)
    }

    @MainActor
    private func selectAll(_ app: XCUIApplication) {
        app.descendants(matching: .any)["menu.edit"].firstMatch.tap()
        app.buttons["모두 선택"].tap()
    }

    @MainActor
    private func frame(_ app: XCUIApplication, _ text: String) -> CGRect {
        app.staticTexts[text].firstMatch.frame
    }

    @MainActor
    func test왼쪽_정렬과_쌓기() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("left1", CGVector(dx: 0.15, dy: 0.2)), ("left2", CGVector(dx: 0.45, dy: 0.32))])
        selectAll(app)

        app.descendants(matching: .any)["menu.arrange"].firstMatch.tap()
        app.buttons["왼쪽"].tap()
        XCTAssertEqual(frame(app, "left1").minX, frame(app, "left2").minX, accuracy: 2, "왼쪽 정렬")

        app.descendants(matching: .any)["menu.arrange"].firstMatch.tap()
        app.buttons["세로로 붙여 쌓기"].tap()
        let a = frame(app, "left1"), b = frame(app, "left2")
        XCTAssertGreaterThan(b.minY, a.maxY - 2, "두 번째 노트가 첫 노트 바로 아래")
        XCTAssertLessThan(b.minY - a.maxY, 40, "붙어서 쌓임")
    }

    @MainActor
    func test배경_영역_만들고_끌면_노트도_같이_움직인다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("inside", CGVector(dx: 0.3, dy: 0.25))])
        app.staticTexts["inside"].tap()

        app.descendants(matching: .any)["menu.arrange"].firstMatch.tap()
        app.buttons["영역으로 묶기"].firstMatch.tap()
        let region = app.descendants(matching: .any).matching(identifier: "region").firstMatch
        XCTAssertTrue(region.waitForExistence(timeout: 2), "배경 영역이 생겨야 함")
        closeStylePanel(app) // 묶으면 이름 붙이기 패널이 열린다

        let before = frame(app, "inside")
        let corner = region.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.1))
        corner.press(forDuration: 0.1, thenDragTo: corner.withOffset(CGVector(dx: 120, dy: 40)))
        let after = frame(app, "inside")
        XCTAssertGreaterThan(after.minX - before.minX, 60, "영역을 끌면 안의 노트도 이동 (\(before.minX) → \(after.minX))")
        XCTAssertEqual(app.state, .runningForeground)
    }

    @MainActor
    func test스타일_패널로_색과_모양_바꾸기() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("styled", CGVector(dx: 0.3, dy: 0.25))])
        app.staticTexts["styled"].tap()

        openStylePanel(app)
        XCTAssertTrue(app.descendants(matching: .any)["panel.style"].waitForExistence(timeout: 2), "스타일 패널이 열려야 함")
        let swatch = app.buttons["swatch.#FFF6D5"].firstMatch
        scrollPanel(app, to: swatch)
        swatch.tap()
        let size = app.descendants(matching: .any)["style.fontSize"].firstMatch
        scrollPanel(app, to: size)
        size.buttons.element(boundBy: 1).tap() // +
        XCTAssertEqual(app.state, .runningForeground)
        XCTAssertTrue(app.staticTexts["글자 크기 16"].waitForExistence(timeout: 2), "글자 크기 14 → 16")
    }

    @MainActor
    func test검색으로_찾은_노트만_선택된다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("apple pie", CGVector(dx: 0.15, dy: 0.2)), ("banana", CGVector(dx: 0.5, dy: 0.3))])

        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 3), "검색 칸이 있어야 함")
        search.tap()
        search.typeText("APPLE\n")
        app.buttons["삭제"].firstMatch.tap()

        XCTAssertFalse(app.staticTexts["apple pie"].waitForExistence(timeout: 1), "찾은 노트만 지워짐")
        XCTAssertTrue(app.staticTexts["banana"].exists)
    }

    @MainActor
    func test내보내기_메뉴에_새_형식이_있다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("export", CGVector(dx: 0.3, dy: 0.25))])
        app.buttons["내보내기"].firstMatch.tap()
        for name in ["PNG 이미지", "SVG 벡터", "PDF 문서", "목차로 (Markdown)…", "목차로 (OPML)…"] {
            XCTAssertTrue(app.buttons[name].waitForExistence(timeout: 2), "\(name) 메뉴")
        }
        app.buttons["목차로 (Markdown)…"].tap()
        // 저장 전에 개요 미리보기가 뜬다
        XCTAssertTrue(app.descendants(matching: .any)["outline.row"].firstMatch.waitForExistence(timeout: 3), "개요 미리보기")
        app.buttons["outline.save"].firstMatch.tap()
        // 저장 창이 뜨면 취소
        let cancel = app.buttons["취소"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 5), "저장 창이 떠야 함")
        cancel.tap()
        XCTAssertEqual(app.state, .runningForeground)
    }

    // MARK: - 연결 (실제로 연결선이 생겼는지 DEBUG 라벨의 links= 로 확인)

    @MainActor
    private func debugInfo(_ app: XCUIApplication) -> String {
        app.staticTexts["debug.undo"].firstMatch.label
    }

    @MainActor
    private func waitFor(_ app: XCUIApplication, _ text: String, timeout: TimeInterval = 3) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if debugInfo(app).contains(text) { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return false
    }

    @MainActor
    func test노트를_다른_노트_위에_놓으면_연결된다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("dropA", CGVector(dx: 0.2, dy: 0.2)), ("dropB", CGVector(dx: 0.55, dy: 0.3))])
        let before = frame(app, "dropA")
        app.staticTexts["dropA"].press(forDuration: 0.2, thenDragTo: app.staticTexts["dropB"])
        XCTAssertTrue(waitFor(app, "links=1"), "놓으면 연결돼야 함: \(debugInfo(app))")
        XCTAssertEqual(frame(app, "dropA").minX, before.minX, accuracy: 2, "연결할 땐 노트가 제자리")
    }

    @MainActor
    func test연결_핸들로_이으면_연결선이_생긴다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("from", CGVector(dx: 0.2, dy: 0.2)), ("to", CGVector(dx: 0.6, dy: 0.3))])
        app.staticTexts["from"].tap()
        let handle = app.descendants(matching: .any)["handle.link"].firstMatch
        XCTAssertTrue(handle.waitForExistence(timeout: 2), "선택하면 연결 핸들이 보여야 함")
        handle.press(forDuration: 0.1, thenDragTo: app.staticTexts["to"])
        XCTAssertTrue(waitFor(app, "links=1"), "핸들로 이으면 연결돼야 함: \(debugInfo(app))")
    }

    @MainActor
    func test연결_그리기_모드로_노트끼리_선을_그으면_연결된다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("lineA", CGVector(dx: 0.2, dy: 0.2)), ("lineB", CGVector(dx: 0.6, dy: 0.3))])
        app.buttons["bar.connectMode"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["hint.connectMode"].waitForExistence(timeout: 2), "안내가 보여야 함")

        let before = frame(app, "lineA")
        app.staticTexts["lineA"].press(forDuration: 0.05, thenDragTo: app.staticTexts["lineB"])
        XCTAssertTrue(waitFor(app, "links=1"), "선을 그으면 연결: \(debugInfo(app))")
        XCTAssertEqual(frame(app, "lineA").minX, before.minX, accuracy: 2, "연결 모드에선 노트가 움직이지 않음")

        // 같은 두 노트에 다시 그으면 연결이 끊긴다
        app.staticTexts["lineA"].press(forDuration: 0.05, thenDragTo: app.staticTexts["lineB"])
        XCTAssertTrue(waitFor(app, "links=0"), "다시 그으면 해제: \(debugInfo(app))")
    }

    @MainActor
    func test연결_그리기로_빈곳에_그으면_연결된_새_노트가_생긴다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("parent", CGVector(dx: 0.2, dy: 0.2))])
        app.buttons["bar.connectMode"].tap()

        let empty = canvas(app).coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.32))
        app.staticTexts["parent"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: empty)
        XCTAssertTrue(editor(app).waitForExistence(timeout: 3), "빈 곳에서 손을 떼면 새 노트 입력이 시작돼야 함")
        editor(app).typeText("child")
        tapEmpty(app)

        XCTAssertTrue(app.staticTexts["child"].waitForExistence(timeout: 2))
        XCTAssertTrue(waitFor(app, "links=1"), "새 노트가 연결돼야 함: \(debugInfo(app))")
        XCTAssertTrue(waitFor(app, "notes=2"))

        // 한 번의 실행 취소로 새 노트와 연결이 함께 사라진다
        app.buttons["bar.undo"].tap()
        XCTAssertTrue(waitFor(app, "links=0") && waitFor(app, "notes=1"), "실행 취소 1번: \(debugInfo(app))")
    }

    @MainActor
    func test연결_그리기로_빈곳에_긋고_아무것도_안_쓰면_아무것도_안_남는다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("alone", CGVector(dx: 0.2, dy: 0.2))])
        app.buttons["bar.connectMode"].tap()
        let empty = canvas(app).coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.32))
        app.staticTexts["alone"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: empty)
        XCTAssertTrue(editor(app).waitForExistence(timeout: 3))
        tapEmpty(app)
        XCTAssertTrue(waitFor(app, "links=0") && waitFor(app, "notes=1"), "빈 노트·연결 남지 않음: \(debugInfo(app))")
    }

    // MARK: - 이미지 · 모양 · 빠른 스타일 · 선 스타일

    /// 스타일 패널 안에서 요소가 보일 때까지 위로 밀어 올린다
    @MainActor
    private func scrollPanel(_ app: XCUIApplication, to element: XCUIElement) {
        let panel = app.descendants(matching: .any)["panel.style"].firstMatch
        // 한 번에 휙 넘기면 줄을 지나쳐 버리므로 짧게 끌어서 조금씩 내린다
        for _ in 0..<12 where !(element.exists && element.isHittable) {
            let from = panel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            from.press(forDuration: 0.05, thenDragTo: panel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
        }
    }

    @MainActor
    func test붙여넣기로_이미지_노트가_생기고_빈곳을_눌러도_남는다() throws {
        // 앱이 시작할 때 클립보드에 빨간 사각형 그림을 올려 두게 한다 (DEBUG 전용)
        let app = launchWithNewBoard(environment: ["SCATTER_TEST_PASTE_IMAGE": "1"])
        app.descendants(matching: .any)["menu.image"].firstMatch.tap()
        app.buttons["붙여넣기"].firstMatch.tap()

        XCTAssertTrue(waitFor(app, "images=1", timeout: 5), "이미지 자산이 생겨야 함: \(debugInfo(app))")
        XCTAssertTrue(waitFor(app, "notes=1"))
        tapEmpty(app)
        XCTAssertTrue(waitFor(app, "notes=1"), "글자 없는 이미지 노트도 남아야 함: \(debugInfo(app))")

        app.buttons["bar.undo"].tap()
        XCTAssertTrue(waitFor(app, "notes=0"), "실행 취소로 이미지 노트가 사라짐: \(debugInfo(app))")
    }

    @MainActor
    func test모양_고르기로_구름과_메모지로_바꾼다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("shape", CGVector(dx: 0.3, dy: 0.25))])
        app.staticTexts["shape"].tap()
        openStylePanel(app)

        let cloud = app.buttons["shape.cloud"].firstMatch
        XCTAssertTrue(cloud.waitForExistence(timeout: 2), "모양 고르기 칸이 있어야 함")
        scrollPanel(app, to: cloud)
        cloud.tap()
        XCTAssertTrue(waitFor(app, "border=cloud"), "구름 모양: \(debugInfo(app))")
        app.buttons["shape.sticky"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "border=sticky"), "메모지 모양: \(debugInfo(app))")
        app.buttons["shape.ellipse"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "border=ellipse"), "타원: \(debugInfo(app))")
        XCTAssertEqual(app.state, .runningForeground)
    }

    @MainActor
    func test빠른_스타일_제목을_누르면_글자가_커진다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("quick", CGVector(dx: 0.3, dy: 0.25))])
        app.staticTexts["quick"].tap()
        openStylePanel(app)

        let title = app.buttons["quick.title"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 2), "빠른 스타일이 있어야 함")
        title.tap()
        XCTAssertTrue(waitFor(app, "size=22"), "제목 스타일은 22pt: \(debugInfo(app))")
        app.buttons["quick.memo"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "border=sticky"), "메모 스타일은 메모지 모양: \(debugInfo(app))")
    }

    @MainActor
    func test연결선을_파선_곡선_굵게로_바꾼다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("lsA", CGVector(dx: 0.2, dy: 0.2)), ("lsB", CGVector(dx: 0.6, dy: 0.3))])
        app.staticTexts["lsA"].press(forDuration: 0.2, thenDragTo: app.staticTexts["lsB"])
        XCTAssertTrue(waitFor(app, "links=1"), "먼저 연결: \(debugInfo(app))")
        XCTAssertTrue(waitFor(app, "line=dotted,straight,1.5"))

        selectAll(app)
        openStylePanel(app)
        XCTAssertTrue(app.descendants(matching: .any)["panel.style"].waitForExistence(timeout: 2))
        let kind = app.descendants(matching: .any)["line.kind"].firstMatch
        scrollPanel(app, to: kind)
        XCTAssertTrue(kind.exists, "두 노트를 고르면 연결선 설정이 보여야 함")
        kind.buttons["파선"].tap()
        XCTAssertTrue(waitFor(app, "line=dashed"), "파선: \(debugInfo(app))")

        let width = app.descendants(matching: .any)["line.width"].firstMatch
        scrollPanel(app, to: width)
        width.buttons["굵게"].tap()
        XCTAssertTrue(waitFor(app, ",3.0"), "굵게: \(debugInfo(app))")

        let curved = app.switches["line.curved"].firstMatch
        scrollPanel(app, to: curved)
        curved.switches.firstMatch.exists ? curved.switches.firstMatch.tap() : curved.tap()
        XCTAssertTrue(waitFor(app, "line=dashed,curved,3.0"), "곡선: \(debugInfo(app))")
    }

    @MainActor
    private func openStylePanel(_ app: XCUIApplication) {
        let panel = app.descendants(matching: .any)["panel.style"].firstMatch
        if !debugInfo(app).contains("panel=true") { app.buttons["button.style"].firstMatch.tap() }
        XCTAssertTrue(waitFor(app, "panel=true"), "스타일 패널 열기: \(debugInfo(app))")
        _ = panel.waitForExistence(timeout: 2)
    }

    @MainActor
    private func closeStylePanel(_ app: XCUIApplication) {
        if debugInfo(app).contains("panel=true") { app.buttons["button.style"].firstMatch.tap() }
        _ = waitFor(app, "panel=false")
    }

    /// 두 노트 사이 연결선의 가운데를 누른다
    @MainActor
    private func tapLink(_ app: XCUIApplication, _ a: String, _ b: String) {
        let fa = frame(app, a), fb = frame(app, b)
        let mid = CGVector(dx: (fa.midX + fb.midX) / 2, dy: (fa.midY + fb.midY) / 2)
        app.coordinate(withNormalizedOffset: .zero).withOffset(mid).tap()
    }

    @MainActor
    func test선을_누르면_연결선_막대로_하나만_바꾸고_지운다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("lbA", CGVector(dx: 0.15, dy: 0.22)), ("lbB", CGVector(dx: 0.6, dy: 0.22))])
        app.staticTexts["lbA"].press(forDuration: 0.2, thenDragTo: app.staticTexts["lbB"])
        XCTAssertTrue(waitFor(app, "links=1"), "먼저 연결: \(debugInfo(app))")
        XCTAssertTrue(app.descendants(matching: .any)["toast"].waitForExistence(timeout: 2), "연결됐다는 알림")

        tapLink(app, "lbA", "lbB")
        XCTAssertTrue(waitFor(app, "selLink=true"), "선을 누르면 골라짐: \(debugInfo(app))")
        XCTAssertTrue(app.descendants(matching: .any)["linkbar"].waitForExistence(timeout: 2), "연결선 막대")

        app.buttons["linkbar.kind.solid"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "line=solid"), "실선: \(debugInfo(app))")
        app.buttons["linkbar.width.30"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "line=solid,straight,3.0"), "굵게: \(debugInfo(app))")
        app.buttons["linkbar.curved"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "line=solid,curved,3.0"), "곡선: \(debugInfo(app))")

        app.buttons["linkbar.delete"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "links=0") && waitFor(app, "selLink=false"), "선 삭제: \(debugInfo(app))")
        XCTAssertTrue(waitFor(app, "notes=2"), "노트는 남음")
        app.buttons["bar.undo"].tap()
        XCTAssertTrue(waitFor(app, "links=1"), "실행 취소로 선이 돌아옴: \(debugInfo(app))")
    }

    @MainActor
    func test빈곳을_누르면_연결선_선택이_풀린다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("ufA", CGVector(dx: 0.15, dy: 0.22)), ("ufB", CGVector(dx: 0.6, dy: 0.22))])
        app.staticTexts["ufA"].press(forDuration: 0.2, thenDragTo: app.staticTexts["ufB"])
        XCTAssertTrue(waitFor(app, "links=1"))
        tapLink(app, "ufA", "ufB")
        XCTAssertTrue(waitFor(app, "selLink=true"))
        tapEmpty(app)
        XCTAssertTrue(waitFor(app, "selLink=false"), "빈 곳 탭으로 해제: \(debugInfo(app))")
        XCTAssertTrue(waitFor(app, "notes=2"), "한 번 탭은 새 노트를 만들지 않음")
    }

    @MainActor
    func test선택_모드에서_노트를_차례로_누르면_여러_개가_골라진다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("smA", CGVector(dx: 0.15, dy: 0.2)), ("smB", CGVector(dx: 0.55, dy: 0.3))])
        app.buttons["bar.selectMode"].tap()
        app.staticTexts["smA"].tap()
        app.staticTexts["smB"].tap()
        app.buttons["삭제"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "notes=0"), "둘 다 지워져야 함: \(debugInfo(app))")
    }

    @MainActor
    func test스타일_패널은_오른쪽에_붙어_노트를_가리지_않는다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("side", CGVector(dx: 0.25, dy: 0.25))])
        app.staticTexts["side"].tap()
        let before = frame(app, "side")
        openStylePanel(app)
        let panel = app.descendants(matching: .any)["panel.style"].firstMatch
        XCTAssertTrue(panel.exists)
        RunLoop.current.run(until: Date().addingTimeInterval(0.6)) // 패널 열리는 애니메이션
        let note = frame(app, "side")
        XCTAssertEqual(note.minX, before.minX, accuracy: 3, "패널이 열려도 노트가 옆으로 밀리지 않음")
        XCTAssertGreaterThan(panel.frame.minX, note.maxX, "패널이 노트 오른쪽에 있어야 함")
        XCTAssertTrue(app.staticTexts["side"].isHittable, "노트를 계속 누를 수 있어야 함")
        // 패널을 연 채로 다른 노트를 골라도 패널이 그 노트를 따라간다
        app.buttons["quick.memo"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "border=sticky"), "\(debugInfo(app))")
        closeStylePanel(app)
        XCTAssertTrue(waitFor(app, "panel=false"), "다시 누르면 닫힘")
    }

    @MainActor
    func test개요_미리보기는_연결을_따라_위계를_보여준다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("chapter", CGVector(dx: 0.3, dy: 0.12)), ("section", CGVector(dx: 0.3, dy: 0.32))])
        app.staticTexts["section"].press(forDuration: 0.2, thenDragTo: app.staticTexts["chapter"])
        XCTAssertTrue(waitFor(app, "links=1"))
        app.buttons["내보내기"].firstMatch.tap()
        app.buttons["목차로 (Markdown)…"].tap()
        let raw = app.descendants(matching: .any)["outline.raw"].firstMatch
        XCTAssertTrue(raw.waitForExistence(timeout: 3))
        let text = raw.label
        XCTAssertTrue(text.contains("- chapter") && text.contains("  - section"), "chapter 아래에 section: \(text)")
        app.buttons["닫기"].firstMatch.tap()
        XCTAssertFalse(raw.waitForExistence(timeout: 1))
    }

    @MainActor
    func test노트를_고르면_동작_바에서_영역으로_묶는다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("grp", CGVector(dx: 0.3, dy: 0.25))])
        XCTAssertFalse(app.buttons["bar.group"].firstMatch.isEnabled, "고른 노트가 없으면 흐림")
        app.staticTexts["grp"].tap()
        let group = app.buttons["bar.group"].firstMatch
        XCTAssertTrue(group.waitForExistence(timeout: 2), "노트를 고르면 묶기 버튼")
        group.tap()
        XCTAssertTrue(app.descendants(matching: .any)["region"].firstMatch.waitForExistence(timeout: 2), "배경 영역이 생김")
    }

    @MainActor
    func test키보드_위_막대로_굵게() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.25))
        let bold = app.buttons["kb.bold"].firstMatch
        XCTAssertTrue(bold.waitForExistence(timeout: 3), "키보드 위 굵게 버튼")
        bold.tap()
        editor(app).typeText("hi")
        XCTAssertEqual(editor(app).value as? String, "**hi**")
        app.buttons["kb.done"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["hi"].waitForExistence(timeout: 2), "편집이 끝나면 굵은 글자로 보임")
    }

    @MainActor
    func test영역으로_묶고_이름을_붙이면_목차의_장이_된다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("ch1note", CGVector(dx: 0.3, dy: 0.2))])
        app.staticTexts["ch1note"].tap()
        app.buttons["bar.group"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "panel=true"), "묶으면 이름 붙이기 패널이 열림: \(debugInfo(app))")
        let field = app.textFields["style.regionTitle"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 2), "영역 제목 칸")
        field.tap()
        field.typeText("첫째 장\n")
        closeStylePanel(app)

        app.buttons["내보내기"].firstMatch.tap()
        app.buttons["목차로 (Markdown)…"].tap()
        let raw = app.descendants(matching: .any)["outline.raw"].firstMatch
        XCTAssertTrue(raw.waitForExistence(timeout: 3))
        XCTAssertTrue(raw.label.contains("## 첫째 장"), "영역 제목이 장 머리글로: \(raw.label)")
        XCTAssertTrue(raw.label.contains("- ch1note"))
        app.buttons["닫기"].firstMatch.tap()
    }

    @MainActor
    func test동작_바_버튼_자리는_선택과_상관없이_같다() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("fixed", CGVector(dx: 0.3, dy: 0.25))])
        let connect = app.buttons["bar.connectMode"].firstMatch
        let before = connect.frame
        XCTAssertFalse(app.buttons["bar.group"].firstMatch.isEnabled, "고른 노트가 없으면 흐림")
        app.staticTexts["fixed"].tap()
        let enabled = NSPredicate(format: "isEnabled == true")
        XCTAssertEqual(XCTWaiter.wait(for: [expectation(for: enabled, evaluatedWith: app.buttons["bar.group"].firstMatch)], timeout: 3), .completed)
        XCTAssertEqual(connect.frame.minX, before.minX, accuracy: 1, "선 긋기 버튼 자리가 그대로")
    }

    // MARK: - 배경 · 글꼴 · 글자 색 (짧게)

    @MainActor
    func test보드_배경색과_무늬() throws {
        let app = launchWithNewBoard()
        openStylePanel(app) // 아무것도 안 고르면 보드 꾸미기
        let cream = app.buttons["swatch.#FFF8E1"].firstMatch
        XCTAssertTrue(cream.waitForExistence(timeout: 2), "보드 배경색 칸")
        cream.tap()
        XCTAssertTrue(waitFor(app, "bg=#FFF8E1"), "\(debugInfo(app))")
        app.descendants(matching: .any)["board.pattern"].firstMatch.buttons["점"].tap()
        XCTAssertTrue(waitFor(app, "pat=dots"), "\(debugInfo(app))")
    }

    @MainActor
    func test노트_글꼴을_명조로() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("font", CGVector(dx: 0.25, dy: 0.25))])
        app.staticTexts["font"].tap()
        openStylePanel(app)
        let menu = app.descendants(matching: .any)["style.font"].firstMatch
        scrollPanel(app, to: menu)
        menu.tap()
        app.buttons["명조"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "font=serif"), "\(debugInfo(app))")
    }

    @MainActor
    func test키보드_막대로_글자에_색() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.3, dy: 0.25))
        let color = app.buttons["kb.color"].firstMatch
        XCTAssertTrue(color.waitForExistence(timeout: 3), "글자 색 버튼")
        color.tap()
        app.buttons["빨강"].firstMatch.tap()
        editor(app).typeText("hi")
        app.buttons["kb.done"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "text={#E53935}hi{/}"), "\(debugInfo(app))")
        XCTAssertTrue(app.staticTexts["hi"].waitForExistence(timeout: 2), "표시는 숨기고 글자만 보임")
    }

    // MARK: - 빠른 연속 입력 · 화면 크기

    @MainActor
    func test다음_노트로_연달아_입력() throws {
        let app = launchWithNewBoard()
        createNote(app, at: CGVector(dx: 0.2, dy: 0.12))
        editor(app).typeText("one")
        app.buttons["kb.next"].firstMatch.tap()
        editor(app).typeText("two")
        app.buttons["kb.next"].firstMatch.tap()
        editor(app).typeText("three")
        app.buttons["kb.done"].firstMatch.tap()
        XCTAssertTrue(waitFor(app, "notes=3"), "\(debugInfo(app))")
        let one = frame(app, "one"), two = frame(app, "two"), three = frame(app, "three")
        XCTAssertEqual(two.minX, one.minX, accuracy: 2, "같은 줄에 맞춰")
        XCTAssertGreaterThan(two.minY, one.maxY, "바로 아래")
        XCTAssertGreaterThan(three.minY, two.maxY)
    }

    @MainActor
    func test세로_화면에서도_도구가_다_보인다() throws {
        XCUIDevice.shared.orientation = .portrait
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .landscapeLeft }
        let app = launchWithNewBoard()
        sleep(1)
        let shot = { (name: String) in
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = name
            a.lifetime = .keepAlways
            self.add(a)
        }
        shot("세로-빈-보드")
        for id in ["menu.image", "menu.edit", "menu.arrange", "button.style", "menu.zoom"] {
            XCTAssertTrue(app.descendants(matching: .any)[id].firstMatch.isHittable, "세로에서 툴바 \(id)")
        }
        for id in ["bar.newNote", "bar.selectMode", "bar.connectMode", "bar.group", "bar.undo", "bar.redo"] {
            XCTAssertTrue(app.buttons[id].firstMatch.isHittable, "세로에서 동작 바 \(id)")
        }
        makeNotes(app, [("pA", CGVector(dx: 0.15, dy: 0.15)), ("pB", CGVector(dx: 0.6, dy: 0.15))])
        app.staticTexts["pA"].press(forDuration: 0.2, thenDragTo: app.staticTexts["pB"])
        XCTAssertTrue(waitFor(app, "links=1"))
        tapLink(app, "pA", "pB")
        XCTAssertTrue(app.descendants(matching: .any)["linkbar"].waitForExistence(timeout: 2))
        shot("세로-연결선-막대")
        // 막대가 좁으면 가로로 밀어서 끝 버튼까지 닿는다
        let del = app.buttons["linkbar.delete"].firstMatch
        if !del.isHittable { app.descendants(matching: .any)["linkbar"].firstMatch.swipeLeft() }
        XCTAssertTrue(del.isHittable, "연결선 막대 삭제 버튼에 닿아야 함")
        app.buttons["linkbar.close"].firstMatch.tap()

        app.staticTexts["pA"].tap()
        openStylePanel(app)
        shot("세로-스타일-패널")
        XCTAssertTrue(app.buttons["quick.title"].firstMatch.waitForExistence(timeout: 2), "세로에서 스타일 패널")
        closeStylePanel(app)
    }

    // MARK: - 문서 목록 미리보기 · 앱 아이콘 (눈으로 확인용 스크린샷)

    @MainActor
    func test문서_목록에_보드_그림_미리보기() throws {
        let app = launchWithNewBoard()
        makeNotes(app, [("thumbA", CGVector(dx: 0.2, dy: 0.2)), ("thumbB", CGVector(dx: 0.55, dy: 0.3))])
        app.staticTexts["thumbA"].press(forDuration: 0.2, thenDragTo: app.staticTexts["thumbB"])
        sleep(4) // 바뀐 뒤 2초 뒤에 미리보기를 그린다
        app.buttons["BackButton"].firstMatch.tap()
        sleep(3)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "문서-목록-미리보기"
        a.lifetime = .keepAlways
        add(a)
        XCUIDevice.shared.press(.home)
        sleep(2)
        let h = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        h.name = "홈-화면-아이콘"
        h.lifetime = .keepAlways
        add(h)
        app.activate()
        // 정리(teardown)는 문서 선택 화면에서 이 문서를 지운다
    }

    // MARK: - 화면 투어 (사용자 테스트용 스크린샷; SCATTER_TOUR=1 일 때만)

    @MainActor
    private func shot(_ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    @MainActor
    private func closePopover(_ app: XCUIApplication) {
        let dismiss = app.otherElements["PopoverDismissRegion"].firstMatch
        if dismiss.exists { dismiss.tap() }
    }

    @MainActor
    private func quick(_ app: XCUIApplication, _ text: String, _ style: String) {
        app.staticTexts[text].firstMatch.tap()
        openStylePanel(app)
        let b = app.buttons["quick.\(style)"].firstMatch
        guard b.waitForExistence(timeout: 2) else { return }
        for _ in 0..<10 where !b.isHittable { RunLoop.current.run(until: Date().addingTimeInterval(0.3)) }
        b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        closeStylePanel(app) // 열어 두면 보드가 좁아져 오른쪽 노트를 가린다
    }

    @MainActor
    func test투어_화면_스크린샷() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SCATTER_TOUR"] == "1", "스크린샷 투어할 때만 실행")
        let app = launchWithNewBoard(environment: ["SCATTER_TEST_PASTE_IMAGE": "1"])
        shot("01-빈-보드")

        makeNotes(app, [
            ("기말 과제 계획", CGVector(dx: 0.38, dy: 0.12)),
            ("자료 조사", CGVector(dx: 0.12, dy: 0.26)),
            ("질문: 분량은 몇 쪽?", CGVector(dx: 0.62, dy: 0.26)),
            // 키보드 위 막대 높이만큼 위쪽에 둔다
            ("금요일 마감", CGVector(dx: 0.12, dy: 0.34)),
            ("초안 쓰기", CGVector(dx: 0.62, dy: 0.34)),
        ])
        for child in ["자료 조사", "질문: 분량은 몇 쪽?", "초안 쓰기"] {
            app.staticTexts[child].firstMatch.press(forDuration: 0.2, thenDragTo: app.staticTexts["기말 과제 계획"].firstMatch)
        }
        app.staticTexts["금요일 마감"].firstMatch.press(forDuration: 0.2, thenDragTo: app.staticTexts["초안 쓰기"].firstMatch)
        shot("02-노트와-기본-연결선")

        quick(app, "기말 과제 계획", "title")
        quick(app, "자료 조사", "highlight")
        quick(app, "질문: 분량은 몇 쪽?", "question")
        quick(app, "금요일 마감", "memo")
        quick(app, "초안 쓰기", "todo")
        closeStylePanel(app)
        tapEmpty(app)
        shot("03-빠른-스타일-적용")

        // 스타일 패널 (노트 하나)
        app.staticTexts["자료 조사"].firstMatch.tap()
        openStylePanel(app)
        _ = app.descendants(matching: .any)["panel.style"].waitForExistence(timeout: 2)
        shot("04-스타일-패널-위")
        app.descendants(matching: .any)["panel.style"].firstMatch.swipeUp()
        shot("05-스타일-패널-아래")
        closeStylePanel(app)

        // 연결선 설정 (두 노트 선택)
        tapEmpty(app)
        selectAll(app)
        openStylePanel(app)
        let kind = app.descendants(matching: .any)["line.kind"].firstMatch
        scrollPanel(app, to: kind)
        if kind.exists { kind.buttons["파선"].tap() }
        let curved = app.switches["line.curved"].firstMatch
        scrollPanel(app, to: curved)
        if curved.exists { curved.tap() }
        shot("06-연결선-설정")
        closeStylePanel(app)
        tapEmpty(app)

        // 이미지 넣기
        app.descendants(matching: .any)["menu.image"].firstMatch.tap()
        shot("07-이미지-넣기-메뉴")
        app.buttons["붙여넣기"].firstMatch.tap()
        _ = waitFor(app, "images=1", timeout: 5)
        tapEmpty(app)
        shot("08-이미지-노트")

        // 연결선 하나 누르기 → 연결선 막대
        tapLink(app, "금요일 마감", "초안 쓰기")
        shot("08b-연결선-막대")
        app.buttons["linkbar.close"].firstMatch.tap()

        // 노트를 고르면 동작 바에 영역으로 묶기
        app.staticTexts["자료 조사"].firstMatch.tap()
        _ = app.buttons["bar.group"].waitForExistence(timeout: 2)
        shot("08c-노트-선택-영역으로-묶기")
        tapEmpty(app)

        // 연결 그리기 모드
        app.buttons["bar.connectMode"].tap()
        shot("09-연결-그리기-모드")
        app.buttons["bar.connectMode"].tap()

        app.descendants(matching: .any)["menu.edit"].firstMatch.tap()
        shot("10-편집-메뉴")
        closePopover(app); tapEmpty(app)
        app.descendants(matching: .any)["menu.arrange"].firstMatch.tap()
        shot("11-정렬-메뉴")
        closePopover(app); tapEmpty(app)
        app.buttons["내보내기"].firstMatch.tap()
        shot("12-내보내기-메뉴")
        let md = app.buttons["목차로 (Markdown)…"].firstMatch
        if md.exists {
            md.tap()
            _ = app.descendants(matching: .any)["outline.row"].firstMatch.waitForExistence(timeout: 3)
            shot("13-개요-미리보기")
            app.buttons["닫기"].firstMatch.tap()
        } else {
            closePopover(app)
        }

        // 편집 중 키보드 위 막대
        createNote(app, at: CGVector(dx: 0.72, dy: 0.12))
        _ = app.buttons["kb.bold"].waitForExistence(timeout: 3)
        editor(app).typeText("새 아이디어")
        shot("14-편집-키보드-막대")
        tapEmpty(app)
    }

    // MARK: - 테스트 문서 정리

    /// 문서를 닫고, 문서 선택 화면에서 `title` 문서를 지운 뒤 사라졌는지 확인한다.
    @MainActor
    static func deleteDocument(named title: String, app: XCUIApplication) {
        guard !title.isEmpty else { return }
        if app.state != .runningForeground { app.launch() }
        let cell = app.cells["\(title).scatter, scatter"].firstMatch
        // 검색 칸이 켜져 있으면 뒤로 가기 전에 닫아야 한다 (첫 번째 뒤로 가기는 검색만 닫음)
        for _ in 0..<4 where !cell.waitForExistence(timeout: 1) {
            // 열린 팝오버(스타일 패널 등)는 바깥을 눌러 닫는다
            let popover = app.otherElements["PopoverDismissRegion"].firstMatch
            if popover.exists { popover.tap(); continue }
            let cancel = app.buttons.matching(NSPredicate(format: "label IN %@", ["취소", "Cancel"])).firstMatch
            if cancel.exists { cancel.tap(); continue }
            let back = app.buttons["BackButton"].firstMatch
            if back.exists { back.tap() }
        }
        // 그래도 못 닫으면 (예: 검색 칸이 키보드를 잡고 있음) 앱을 다시 켜서 문서 선택 화면으로
        if !cell.waitForExistence(timeout: 2) {
            app.terminate()
            app.launch()
            for _ in 0..<2 where !cell.waitForExistence(timeout: 2) {
                let back = app.buttons["BackButton"].firstMatch
                if back.exists { back.tap() }
            }
        }
        guard cell.waitForExistence(timeout: 5) else {
            XCTFail("정리할 문서 \(title) 를 문서 선택 화면에서 찾지 못함")
            return
        }
        cell.press(forDuration: 1.2)
        let delete = app.buttons.matching(NSPredicate(format: "label IN %@", ["삭제", "Delete"])).firstMatch
        guard delete.waitForExistence(timeout: 3) else {
            XCTFail("문서 \(title) 의 삭제 메뉴를 찾지 못함:\n\(app.debugDescription)")
            return
        }
        delete.tap()
        XCTAssertTrue(cell.waitForNonExistence(timeout: 5), "문서 \(title) 가 지워져야 함")
    }

    /// 한 번만 쓰는 정리: 문서 선택 화면에서 위치마다 "무제…" 문서를 모두 지운다.
    /// (현재 위치 → iCloud Drive › Scatter → 나의 iPad › Scatter → 나의 iPad)
    /// 실행: TEST_RUNNER_SCATTER_CLEANUP=1 xcodebuild test … -only-testing:…/test정리_무제_문서_모두_삭제
    @MainActor
    func test정리_무제_문서_모두_삭제() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SCATTER_CLEANUP"] == "1", "정리할 때만 실행")
        XCUIDevice.shared.orientation = .landscapeLeft // 세로면 문서 화면 배치가 달라 "선택" 버튼이 없다
        let app = XCUIApplication()
        app.launch()
        let back = app.buttons["BackButton"].firstMatch
        if back.waitForExistence(timeout: 3), !app.buttons["문서 생성"].exists { back.tap() }

        func cleanHere(_ place: String) {
            let untitled = app.cells.matching(NSPredicate(format: "identifier BEGINSWITH '무제' AND identifier ENDSWITH '.scatter, scatter'"))
            _ = untitled.firstMatch.waitForExistence(timeout: 4)
            let before = untitled.count
            guard before > 0 else {
                print("SCATTER-CLEANUP \(place): 0")
                return
            }
            let select = app.buttons["선택"].firstMatch
            // 문서 화면이 좁게 뜨면 "선택"이 "더 보기" 메뉴 안에 들어가 있다
            if !select.waitForExistence(timeout: 2) {
                let more = app.buttons["OverflowBarButtonItem"].firstMatch
                if more.exists { more.tap() }
            }
            select.tap()
            for cell in untitled.allElementsBoundByIndex { cell.tap() }
            app.buttons.matching(NSPredicate(format: "label IN %@", ["삭제", "Delete"])).firstMatch.tap()
            sleep(2)
            let after = untitled.count
            print("SCATTER-CLEANUP \(place): \(before) → \(after)")
            XCTAssertEqual(after, 0, "\(place) 무제 문서가 남음")
            let done = app.buttons.matching(NSPredicate(format: "label IN %@", ["완료", "Done"])).firstMatch
            if done.exists { done.tap() }
        }

        func open(_ sidebarItem: String, folder: String?) -> Bool {
            let item = app.cells.matching(NSPredicate(format: "identifier == %@", "DOC.sidebar.item.\(sidebarItem)")).firstMatch
            // 문서 선택 화면이 화면 아래쪽 절반에 뜨는 iPadOS 에서는 사이드바 아래 항목이 가려져 있다 → 밀어 올려 찾기
            let sidebarTop = app.cells["DOC.sidebar.item.최근 항목"].firstMatch
            for _ in 0..<4 where !(item.exists && item.isHittable) && sidebarTop.exists {
                sidebarTop.swipeUp()
                sleep(1)
            }
            guard item.waitForExistence(timeout: 3), item.isHittable else {
                // 원인 확인용: 화면에 보이는 칸·버튼 이름
                for line in app.debugDescription.split(separator: "\n")
                where line.contains("Cell") || line.contains("Button") || line.contains("sidebar") {
                    print("SCATTER-CLEANUP-DEBUG \(line.trimmingCharacters(in: .whitespaces).prefix(160))")
                }
                return false
            }
            item.tap()
            sleep(2)
            guard let folder else { return true }
            let cell = app.cells.matching(NSPredicate(format: "identifier BEGINSWITH %@", folder + ",")).firstMatch
            guard cell.waitForExistence(timeout: 4) else { return false }
            cell.tap()
            sleep(2)
            return true
        }

        cleanHere("현재 위치")
        // 최근 항목: 위치와 상관없이 최근에 만든·연 문서가 모두 모인다 (사이드바 맨 위라 항상 보임)
        if open("최근 항목", folder: nil) { cleanHere("최근 항목") }
        if open("iCloud Drive", folder: "Scatter") { cleanHere("iCloud Drive › Scatter") }
        else { print("SCATTER-CLEANUP iCloud Drive › Scatter: 폴더 없음") }
        if open("나의 iPad", folder: "Scatter") { cleanHere("나의 iPad › Scatter") }
        else { print("SCATTER-CLEANUP 나의 iPad › Scatter: 폴더 없음") }
        if open("나의 iPad", folder: nil) { cleanHere("나의 iPad") }
    }

    // MARK: - 도우미

    @MainActor
    private func launchWithNewBoard(environment: [String: String] = [:]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment.merge(environment) { $1 }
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
        // 스타일 패널(옆 칸)은 앱을 다시 켜도 열린 채로 복원된다 → 테스트마다 닫고 시작
        if app.staticTexts["debug.undo"].firstMatch.label.contains("panel=true") {
            app.buttons["button.style"].firstMatch.tap()
        }

        // 테스트가 끝나면 이 테스트가 만든 문서를 문서 선택 화면에서 지운다 (최근 삭제된 항목으로 이동)
        let title = app.navigationBars.firstMatch.identifier
        addTeardownBlock { @MainActor in
            Self.deleteDocument(named: title, app: app)
        }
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
