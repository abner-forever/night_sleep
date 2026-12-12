import Flutter
@testable import Runner
import UIKit
import XCTest

final class RunnerTests: XCTestCase {
  @MainActor
  func testNativeTimeSheetConfirmsSelectedMinutes() async throws {
    try await checkPickerSheet(
      mode: .time, title: "起床提醒时间", initial: ["minutes": 420],
      initialSeconds: 420 * 60, chosenSeconds: (23 * 60 + 45) * 60,
      buttonTitle: "完成", expected: ["minutes": 23 * 60 + 45]
    )
  }

  @MainActor
  func testNativeTimeSheetCancelsWithoutMinutes() async throws {
    try await checkPickerSheet(
      mode: .time, title: "起床提醒时间", initial: ["minutes": 420],
      initialSeconds: 420 * 60, chosenSeconds: (23 * 60 + 45) * 60,
      buttonTitle: "取消", expected: [:]
    )
  }

  @MainActor
  func testNativeDateSheetKeepsHistoricalDatesAndAppliesDarkTheme() async throws {
    let historicalDay = 946_684_800 // 2000-01-01 UTC
    let leapDay = 951_782_400 // 2000-02-29 UTC
    try await checkPickerSheet(
      mode: .date, title: "选择日期",
      initial: ["date": historicalDay * 1000, "firstYear": 2000, "lastYear": 2028],
      initialSeconds: historicalDay, chosenSeconds: leapDay,
      buttonTitle: "完成", expected: ["date": leapDay * 1000], dark: true
    )
  }

  @MainActor
  private func checkPickerSheet(
    mode: GlassPickerSheet.Mode, title heading: String, initial: [String: Any],
    initialSeconds: Int, chosenSeconds: Int, buttonTitle: String,
    expected: [String: Int], dark: Bool = false
  ) async throws {
    let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let originalWindow = scene.keyWindow
    let window = UIWindow(windowScene: scene)
    let host = UIViewController()
    host.overrideUserInterfaceStyle = dark ? .dark : .light
    host.view.backgroundColor = dark
      ? UIColor(red: 0.05, green: 0.12, blue: 0.21, alpha: 1)
      : UIColor(red: 0.94, green: 0.97, blue: 0.99, alpha: 1)
    let toggle = UISwitch()
    toggle.isOn = true
    toggle.translatesAutoresizingMaskIntoConstraints = false
    host.view.addSubview(toggle)
    NSLayoutConstraint.activate([
      toggle.topAnchor.constraint(equalTo: host.view.safeAreaLayoutGuide.topAnchor, constant: 100),
      toggle.trailingAnchor.constraint(equalTo: host.view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
    ])
    window.rootViewController = host
    window.makeKeyAndVisible()
    defer {
      window.isHidden = true
      originalWindow?.makeKey()
    }

    let finished = expectation(description: "Native picker result")
    let surface: UInt32 = dark ? 0xFF132741 : 0xFFF8FCFF
    let theme: [String: Any] = [
      "title": heading, "dark": dark, "surface": NSNumber(value: surface),
      "text": dark ? 0xFFF4F8FF : 0xFF172033,
      "muted": dark ? 0xFF8FA7C4 : 0xFF5B6C81,
      "tint": dark ? 0xFF77ADFF : 0xFF245CCB,
    ]
    let picker = try XCTUnwrap(GlassPickerSheet(
      mode: mode, arguments: initial.merging(theme) { _, style in style }
    ) { result in
      XCTAssertEqual(result as? [String: Int], expected)
      finished.fulfill()
    })
    let sheet = try XCTUnwrap(picker.sheetPresentationController)
    if #available(iOS 16.0, *) {
      XCTAssertEqual(sheet.detents.map(\.identifier), [GlassPickerSheet.compactDetent])
    }
    XCTAssertTrue(sheet.prefersGrabberVisible)
    XCTAssertNil(sheet.preferredCornerRadius)
    XCTAssertFalse(sheet.prefersScrollingExpandsWhenScrolledToEdge)

    await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
      host.present(picker, animated: false) { continuation.resume() }
    }
    let wheels = try XCTUnwrap(picker.view.subviews.compactMap { $0 as? UIDatePicker }.first)
    XCTAssertEqual(wheels.date, Date(timeIntervalSince1970: TimeInterval(initialSeconds)))
    XCTAssertEqual(wheels.datePickerMode, mode == .time ? .time : .date)
    XCTAssertEqual(picker.traitCollection.userInterfaceStyle, dark ? .dark : .light)
    if #available(iOS 16.0, *) {
      let bottomGap = picker.view.safeAreaLayoutGuide.layoutFrame.maxY - wheels.frame.maxY
      XCTAssertGreaterThanOrEqual(bottomGap, 12)
      XCTAssertLessThan(bottomGap, 45, "紧凑档位的滚轮下不应出现大片留白")
      if host.traitCollection.horizontalSizeClass == .regular {
        XCTAssertLessThanOrEqual(picker.view.bounds.width, GlassPickerSheet.preferredWidth + 2)
      }
    }
    XCTAssertTrue(toggle.isOn)
    XCTAssertTrue(toggle.superview === host.view)
    let toolbar = try XCTUnwrap(picker.view.subviews.compactMap { $0 as? UIStackView }.first)
    let title = try XCTUnwrap(toolbar.arrangedSubviews.compactMap { $0 as? UILabel }.first)
    XCTAssertEqual(title.center.x, toolbar.bounds.midX, accuracy: 1)
    let screenshot = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
      window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
    }
    if buttonTitle == "完成" {
      let attachment = XCTAttachment(image: screenshot)
      attachment.name = dark ? "系统日期-深色" : "系统时间-浅色"
      attachment.lifetime = .keepAlways
      add(attachment)
    }

    wheels.setDate(Date(timeIntervalSince1970: TimeInterval(chosenSeconds)), animated: false)
    let button = try XCTUnwrap(toolbar.arrangedSubviews.compactMap { $0 as? UIButton }
      .first { $0.currentTitle == buttonTitle })
    button.sendActions(for: .touchUpInside)
    await fulfillment(of: [finished], timeout: 3)
  }
}
