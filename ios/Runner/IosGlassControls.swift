import Flutter
import UIKit

enum IosGlassControls {
  static let channelName = "night_sleep/ios_glass"

  static func register(with registrar: FlutterPluginRegistrar) -> FlutterMethodChannel {
    let messenger = registrar.messenger()
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    let confirmation = GlassConfirmation()
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "isSupported":
        if #available(iOS 26.0, *) {
          result(true)
        } else {
          result(false)
        }
      case "confirm":
        guard let arguments = call.arguments as? [String: Any],
              let presenter = registrar.viewController else {
          result(nil)
          return
        }
        confirmation.present(from: presenter, arguments: arguments, result: result)
      case "pickTime", "pickDate":
        guard let arguments = call.arguments as? [String: Any],
              let presenter = registrar.viewController,
              presenter.viewIfLoaded?.window != nil,
              presenter.presentedViewController == nil,
              let picker = GlassPickerSheet(
                mode: call.method == "pickDate" ? .date : .time,
                arguments: arguments, result: result
              ) else {
          result(nil)
          return
        }
        presenter.present(picker, animated: !UIAccessibility.isReduceMotionEnabled)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    if #available(iOS 26.0, *) {
      registrar.register(GlassControlFactory(messenger: messenger), withId: channelName)
    }
    return channel
  }
}

final class GlassPickerSheet: UIViewController, UISheetPresentationControllerDelegate {
  enum Mode { case time, date }

  static let compactDetent = UISheetPresentationController.Detent.Identifier("night-picker")
  static let preferredWidth: CGFloat = 420
  private static let topInset: CGFloat = 16
  private static let toolbarHeight: CGFloat = 44
  private static let wheelSpacing: CGFloat = 6
  private static let wheelHeight: CGFloat = 216
  private static let bottomInset: CGFloat = 14
  private static let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar
  }()

  private let picker = UIDatePicker()
  private let mode: Mode
  private let heading: String
  private let arguments: [String: Any]
  private var completion: FlutterResult?

  init?(mode: Mode, arguments: [String: Any], result: @escaping FlutterResult) {
    guard let title = arguments["title"] as? String else { return nil }
    self.mode = mode
    heading = title
    self.arguments = arguments
    completion = result
    super.init(nibName: nil, bundle: nil)
    overrideUserInterfaceStyle = arguments["dark"] as? Bool == true ? .dark : .light
    modalPresentationStyle = .formSheet
    preferredContentSize = CGSize(width: Self.preferredWidth, height: contentHeight)
    picker.datePickerMode = mode == .time ? .time : .date
    picker.preferredDatePickerStyle = .wheels
    picker.locale = Locale(identifier: "zh_CN")
    let calendar = Self.calendar
    picker.calendar = calendar
    picker.timeZone = calendar.timeZone
    switch mode {
    case .time:
      guard let minutes = arguments["minutes"] as? Int,
            (0..<1440).contains(minutes) else { return nil }
      picker.date = Date(timeIntervalSince1970: TimeInterval(minutes * 60))
    case .date:
      guard let milliseconds = arguments["date"] as? NSNumber,
            let firstYear = arguments["firstYear"] as? Int,
            let lastYear = arguments["lastYear"] as? Int,
            let first = calendar.date(from: DateComponents(year: firstYear, month: 1, day: 1)),
            let last = calendar.date(from: DateComponents(year: lastYear, month: 12, day: 31))
      else { return nil }
      picker.minimumDate = first
      picker.maximumDate = last
      picker.date = Date(timeIntervalSince1970: milliseconds.doubleValue / 1000)
    }

    if let sheet = sheetPresentationController {
      if #available(iOS 16.0, *) {
        sheet.detents = [.custom(identifier: Self.compactDetent) { [weak self] context in
          guard let self else { return nil }
          // 自定义档位以安全区计算，系统会补上底部 Home Indicator 的空间。
          return min(self.contentHeight, context.maximumDetentValue)
        }]
        sheet.selectedDetentIdentifier = Self.compactDetent
      } else {
        sheet.detents = [.medium(), .large()]
      }
      sheet.prefersGrabberVisible = true
      sheet.prefersEdgeAttachedInCompactHeight = true
      sheet.widthFollowsPreferredContentSizeWhenEdgeAttached = true
      sheet.prefersScrollingExpandsWhenScrolledToEdge = false
      if let radius = arguments["cornerRadius"] as? NSNumber {
        sheet.preferredCornerRadius = CGFloat(radius.doubleValue)
      }
      sheet.delegate = self
    }
  }

  required init?(coder: NSCoder) { nil }

  private var contentHeight: CGFloat {
    let headline = UIFont.preferredFont(forTextStyle: .headline, compatibleWith: traitCollection)
    let header = max(Self.toolbarHeight, ceil(headline.lineHeight * 2))
    return Self.topInset + header + Self.wheelSpacing + Self.wheelHeight + Self.bottomInset
  }

  private func color(_ key: String, fallback: UIColor) -> UIColor {
    guard let value = arguments[key] as? NSNumber else { return fallback }
    return glassColor(value.uint32Value)
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = color("surface", fallback: .systemBackground)
    view.tintColor = color("tint", fallback: .tintColor)
    let cancel = UIButton(type: .system)
    cancel.setTitle("取消", for: .normal)
    cancel.setTitleColor(color("muted", fallback: .secondaryLabel), for: .normal)
    cancel.contentHorizontalAlignment = .leading
    cancel.addTarget(self, action: #selector(cancelSelection), for: .touchUpInside)
    let done = UIButton(type: .system)
    done.setTitle("完成", for: .normal)
    done.contentHorizontalAlignment = .trailing
    done.addTarget(self, action: #selector(confirmSelection), for: .touchUpInside)
    for button in [cancel, done] {
      button.titleLabel?.font = .preferredFont(forTextStyle: button === done ? .headline : .body)
      button.titleLabel?.adjustsFontForContentSizeCategory = true
      button.setContentCompressionResistancePriority(.required, for: .horizontal)
      button.heightAnchor.constraint(greaterThanOrEqualToConstant: Self.toolbarHeight).isActive = true
      button.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
    }
    let title = UILabel()
    title.text = heading
    title.textColor = color("text", fallback: .label)
    title.font = .preferredFont(forTextStyle: .headline)
    title.adjustsFontForContentSizeCategory = true
    title.textAlignment = .center
    title.numberOfLines = 2
    title.accessibilityTraits = .header
    let toolbar = UIStackView(arrangedSubviews: [cancel, title, done])
    toolbar.alignment = .center
    toolbar.spacing = 12
    toolbar.translatesAutoresizingMaskIntoConstraints = false
    picker.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(toolbar)
    view.addSubview(picker)
    let safe = view.safeAreaLayoutGuide
    let content = UILayoutGuide()
    view.addLayoutGuide(content)
    let wheelHeight = picker.heightAnchor.constraint(equalToConstant: Self.wheelHeight)
    wheelHeight.priority = .defaultHigh
    let wheelWidth = picker.widthAnchor.constraint(equalToConstant: mode == .time ? 224 : 320)
    wheelWidth.priority = .defaultHigh
    NSLayoutConstraint.activate([
      cancel.widthAnchor.constraint(equalTo: done.widthAnchor),
      toolbar.topAnchor.constraint(equalTo: safe.topAnchor, constant: Self.topInset),
      toolbar.leadingAnchor.constraint(equalTo: safe.leadingAnchor, constant: 20),
      toolbar.trailingAnchor.constraint(equalTo: safe.trailingAnchor, constant: -20),
      content.topAnchor.constraint(equalTo: toolbar.bottomAnchor, constant: Self.wheelSpacing),
      content.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -Self.bottomInset),
      content.leadingAnchor.constraint(equalTo: toolbar.leadingAnchor),
      content.trailingAnchor.constraint(equalTo: toolbar.trailingAnchor),
      picker.centerXAnchor.constraint(equalTo: content.centerXAnchor),
      picker.centerYAnchor.constraint(equalTo: content.centerYAnchor),
      picker.widthAnchor.constraint(lessThanOrEqualTo: content.widthAnchor),
      picker.heightAnchor.constraint(lessThanOrEqualTo: content.heightAnchor),
      wheelWidth,
      wheelHeight,
    ])
    if mode == .time {
      let separator = UILabel()
      separator.text = ":"
      separator.font = .monospacedDigitSystemFont(ofSize: 22, weight: .semibold)
      separator.textColor = color("tint", fallback: .secondaryLabel)
      separator.isAccessibilityElement = false
      separator.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(separator)
      NSLayoutConstraint.activate([
        separator.centerXAnchor.constraint(equalTo: picker.centerXAnchor),
        separator.centerYAnchor.constraint(equalTo: picker.centerYAnchor),
      ])
    }
  }

  override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
    super.traitCollectionDidChange(previousTraitCollection)
    if traitCollection.preferredContentSizeCategory != previousTraitCollection?.preferredContentSizeCategory {
      preferredContentSize.height = contentHeight
      if #available(iOS 16.0, *) {
        sheetPresentationController?.invalidateDetents()
      }
    }
  }

  override func accessibilityPerformEscape() -> Bool {
    cancelSelection()
    return true
  }

  @objc private func cancelSelection() { dismissSelection([:]) }

  @objc private func confirmSelection() {
    if mode == .date {
      dismissSelection(["date": Int((picker.date.timeIntervalSince1970 * 1000).rounded())])
    } else {
      let time = Self.calendar.dateComponents([.hour, .minute], from: picker.date)
      dismissSelection(["minutes": (time.hour ?? 0) * 60 + (time.minute ?? 0)])
    }
  }

  private func dismissSelection(_ selection: [String: Int]) {
    dismiss(animated: !UIAccessibility.isReduceMotionEnabled) { self.finish(selection) }
  }

  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
    finish([:])
  }

  private func finish(_ selection: [String: Int]) {
    let result = completion
    completion = nil
    result?(selection)
  }
}

private func glassColor(_ argb: UInt32) -> UIColor {
  UIColor(
    red: CGFloat((argb >> 16) & 0xff) / 255,
    green: CGFloat((argb >> 8) & 0xff) / 255,
    blue: CGFloat(argb & 0xff) / 255,
    alpha: CGFloat(argb >> 24) / 255
  )
}

private final class GlassConfirmation: NSObject, UIGestureRecognizerDelegate {
  private weak var alert: UIAlertController?
  private var outsideTap: UITapGestureRecognizer?
  private var pendingResult: FlutterResult?

  func present(
    from presenter: UIViewController, arguments: [String: Any], result: @escaping FlutterResult
  ) {
    guard pendingResult == nil else {
      result(false)
      return
    }
    guard presenter.viewIfLoaded?.window != nil, presenter.presentedViewController == nil,
          let title = arguments["title"] as? String,
          let message = arguments["message"] as? String,
          let cancelLabel = arguments["cancelLabel"] as? String,
          let confirmLabel = arguments["confirmLabel"] as? String else {
      result(nil)
      return
    }
    let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
    alert.overrideUserInterfaceStyle = arguments["dark"] as? Bool == true ? .dark : .light
    if let tint = arguments["tint"] as? NSNumber {
      alert.view.tintColor = glassColor(tint.uint32Value)
    }
    alert.addAction(UIAlertAction(title: cancelLabel, style: .cancel) { [weak self] _ in
      self?.finish(false)
    })
    let destructive = arguments["destructive"] as? Bool == true
    let style: UIAlertAction.Style = destructive ? .destructive : .default
    let confirm = UIAlertAction(title: confirmLabel, style: style) { [weak self] _ in
      self?.finish(true)
    }
    alert.addAction(confirm)
    if !destructive {
      alert.preferredAction = confirm
    }
    self.alert = alert
    pendingResult = result
    presenter.present(alert, animated: true) { [weak self, weak alert] in
      guard let self, let container = alert?.presentationController?.containerView else { return }
      let tap = UITapGestureRecognizer(target: self, action: #selector(self.cancelFromOutside))
      tap.delegate = self
      container.addGestureRecognizer(tap)
      self.outsideTap = tap
    }
  }

  func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
    guard let view = alert?.view else { return false }
    return !view.bounds.contains(touch.location(in: view))
  }

  @objc private func cancelFromOutside() {
    alert?.dismiss(animated: true) { [weak self] in self?.finish(false) }
  }

  private func finish(_ confirmed: Bool) {
    if let outsideTap { outsideTap.view?.removeGestureRecognizer(outsideTap) }
    outsideTap = nil
    alert = nil
    let result = pendingResult
    pendingResult = nil
    result?(confirmed)
  }
}

@available(iOS 26.0, *)
private final class GlassControlFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?)
    -> FlutterPlatformView {
    let channel = FlutterMethodChannel(
      name: "\(IosGlassControls.channelName)/\(viewId)",
      binaryMessenger: messenger
    )
    return GlassControlView(frame: frame, arguments: args as? [String: Any] ?? [:], channel: channel)
  }
}

@available(iOS 26.0, *)
private final class GlassControlView: NSObject, FlutterPlatformView {
  private let container: UIView
  private let channel: FlutterMethodChannel
  private var committedSwitchValue = false

  init(frame: CGRect, arguments: [String: Any], channel: FlutterMethodChannel) {
    self.channel = channel
    switch arguments["control"] as? String {
    case "tabs":
      container = GlassTabBar(frame: frame, labels: arguments["labels"] as? [String] ?? [])
    case "toggle":
      container = GlassSwitchContainer(frame: frame)
    case "slider":
      container = UISlider(frame: frame)
    default:
      container = UIButton(frame: frame)
    }
    super.init()

    if let tabs = container as? GlassTabBar {
      tabs.onSelect = { [weak self] index in
        self?.channel.invokeMethod("action", arguments: index)
      }
    } else if let toggle = container as? GlassSwitchContainer {
      toggle.control.addTarget(self, action: #selector(switchChanged(_:)), for: .valueChanged)
    } else if let slider = container as? UISlider {
      slider.addTarget(self, action: #selector(sliderChanged(_:)), for: .valueChanged)
    } else if let button = container as? UIButton {
      var configuration = UIButton.Configuration.glass()
      configuration.cornerStyle = .capsule
      configuration.image = UIImage(named: "night-back")?
        .withRenderingMode(.alwaysTemplate).imageFlippedForRightToLeftLayoutDirection()
      configuration.contentInsets = .zero
      configuration.baseForegroundColor = .label
      button.configuration = configuration
      button.addTarget(self, action: #selector(back), for: .primaryActionTriggered)
    }

    apply(arguments, animated: false)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update", let properties = call.arguments as? [String: Any] else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.apply(properties, animated: true)
      result(nil)
    }
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }

  func view() -> UIView { container }

  private func apply(_ properties: [String: Any], animated: Bool) {
    container.overrideUserInterfaceStyle = properties["dark"] as? Bool == true ? .dark : .light
    let tint = (properties["tint"] as? NSNumber).map { glassColor($0.uint32Value) }
    if let tabs = container as? GlassTabBar {
      tabs.tintColor = tint
      tabs.select(index: properties["selected"] as? Int ?? 0)
    } else if let toggle = container as? GlassSwitchContainer {
      committedSwitchValue = properties["value"] as? Bool ?? false
      toggle.control.onTintColor = tint
      toggle.control.isEnabled = properties["enabled"] as? Bool ?? false
      toggle.control.accessibilityLabel = properties["label"] as? String
      toggle.control.setOn(committedSwitchValue, animated: animated)
    } else if let slider = container as? UISlider {
      slider.minimumTrackTintColor = tint
      slider.accessibilityLabel = properties["label"] as? String
      if !slider.isTracking, let value = properties["value"] as? NSNumber {
        slider.setValue(value.floatValue, animated: false)
      }
    } else {
      container.accessibilityLabel = properties["label"] as? String
    }
  }

  @objc private func sliderChanged(_ sender: UISlider) {
    channel.invokeMethod("action", arguments: sender.value)
  }

  @objc private func switchChanged(_ sender: UISwitch) {
    channel.invokeMethod("action", arguments: sender.isOn) { [weak self, weak sender] _ in
      guard let self, let sender, sender.isOn != self.committedSwitchValue else { return }
      // 权限请求和数据库写入可以拒绝这次修改，最终只显示 Flutter 确认过的值。
      sender.setOn(self.committedSwitchValue, animated: true)
    }
  }

  @objc private func back() {
    channel.invokeMethod("action", arguments: nil)
  }
}

@available(iOS 26.0, *)
private final class GlassSwitchContainer: UIView {
  let control = UISwitch()

  override init(frame: CGRect) {
    super.init(frame: frame)
    control.preferredStyle = .sliding
    addSubview(control)
  }

  required init?(coder: NSCoder) { nil }

  override func layoutSubviews() {
    super.layoutSubviews()
    let size = control.intrinsicContentSize
    control.frame = CGRect(
      x: bounds.maxX - size.width, y: bounds.midY - size.height / 2,
      width: size.width, height: size.height
    )
  }

  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    // 把整个 44pt 高的区域交给开关，保留 UIKit 自己的拖动行为。
    guard isUserInteractionEnabled, !isHidden, alpha > 0.01, bounds.contains(point) else {
      return nil
    }
    let hit = super.hitTest(point, with: event)
    return hit === self && control.isEnabled ? control : hit
  }
}

@available(iOS 26.0, *)
private final class GlassTabBar: UIView, UITabBarControllerDelegate {
  private let controller = UITabBarController()
  var onSelect: ((Int) -> Void)?

  init(frame: CGRect, labels: [String]) {
    super.init(frame: frame)
    let symbols = ["home", "log", "stats", "settings"]
    controller.mode = .tabBar
    controller.traitOverrides.horizontalSizeClass = .compact
    controller.tabBarMinimizeBehavior = .never
    controller.tabs = zip(labels, symbols).enumerated().map { index, item in
      let (label, symbol) = item
      let image = UIImage(named: "night-\(symbol)")?.withRenderingMode(.alwaysTemplate)
      let tab = UITab(title: label, image: image, identifier: String(index)) { _ in
        UIViewController()
      }
      if #available(iOS 26.1, *) {
        tab.selectedImage = UIImage(named: "night-\(symbol)-selected")?
          .withRenderingMode(.alwaysTemplate)
      }
      return tab
    }
    controller.delegate = self
    // 空的子控制器只用来承载系统 Tab，页面内容由 Flutter 绘制在玻璃下方。
    controller.view.backgroundColor = .clear
    controller.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
  }

  required init?(coder: NSCoder) { nil }

  override func didMoveToWindow() {
    super.didMoveToWindow()
    if window == nil {
      if controller.parent != nil {
        controller.willMove(toParent: nil)
        controller.view.removeFromSuperview()
        controller.removeFromParent()
      }
    } else if controller.parent == nil {
      var responder = next
      while let current = responder, !(current is UIViewController) {
        responder = current.next
      }
      guard let parent = responder as? UIViewController else { return }
      parent.addChild(controller)
      controller.view.frame = bounds
      addSubview(controller.view)
      controller.didMove(toParent: parent)
    }
  }

  func select(index: Int) {
    guard controller.tabs.indices.contains(index), controller.selectedTab !== controller.tabs[index]
    else { return }
    controller.selectedTab = controller.tabs[index]
  }

  func tabBarController(
    _ tabBarController: UITabBarController, didSelectTab selectedTab: UITab, previousTab: UITab?
  ) {
    guard selectedTab !== previousTab, let index = Int(selectedTab.identifier) else { return }
    onSelect?(index)
  }
}
