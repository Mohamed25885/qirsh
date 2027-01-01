import XCTest

final class ShareTests: XCTestCase {
  let qirsh = XCUIApplication(bundleIdentifier: "com.qirsh.app")

  override func setUp() { continueAfterFailure = false }

  private func shot(_ name: String) {
    let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    a.name = name
    a.lifetime = .keepAlways
    add(a)
  }

  private func any(_ app: XCUIApplication, _ text: String) -> XCUIElement {
    app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
  }

  private func share(_ what: String) {
    let host = XCUIApplication(bundleIdentifier: "com.example.ShareHost")
    host.terminate()
    host.launchArguments = [what]
    host.launch()
    let target = host.descendants(matching: .any).matching(NSPredicate(format: "label == 'Qirsh'")).firstMatch
    let there = target.waitForExistence(timeout: 30)
    shot("share sheet \(what)")
    if !there { print(host.debugDescription) }
    XCTAssertTrue(there, "Qirsh is not in the share sheet")
    target.tap()
  }

  private func expectInQirsh(_ text: String, within: TimeInterval = 60) {
    let came = qirsh.wait(for: .runningForeground, timeout: 40)
    let found = came && any(qirsh, text).waitForExistence(timeout: within)
    shot("after: \(text)")
    if !found { print(qirsh.debugDescription) }
    XCTAssertTrue(came, "Qirsh did not open")
    XCTAssertTrue(found, "no \(text)")
  }

  func test1SetUp() {
    qirsh.launch()
    for _ in 0..<2 {
      let next = qirsh.buttons["Continue"]
      XCTAssertTrue(next.waitForExistence(timeout: 90))
      next.tap()
      sleep(3)
    }
    let later = qirsh.buttons["Not now"]
    XCTAssertTrue(later.waitForExistence(timeout: 20))
    later.tap()
    sleep(5)
    shot("set up")
  }

  func test2PhotoWhileQirshIsOpen() {
    share("photo")
    expectInQirsh("Reading your receipt")
    sleep(3)
    let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    if board.buttons["Allow"].waitForExistence(timeout: 5) { board.buttons["Allow"].tap() }
    sleep(40)
    shot("read")
    print(qirsh.debugDescription)
  }

  func test3PhotoWhileQirshIsClosed() {
    qirsh.terminate()
    share("photo")
    expectInQirsh("Reading your receipt")
    sleep(40)
    shot("read from closed")
  }

  func test4Text() {
    share("text")
    expectInQirsh("Inbox")
  }
}
