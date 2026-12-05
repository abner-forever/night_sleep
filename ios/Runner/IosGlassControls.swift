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
        guard #available(iOS 26.0, *),
              let arguments = call.arguments as? [String: Any],
              let presenter = registrar.viewController else {
          result(nil)
          return
        }
        confirmation.present(from: presenter, arguments: arguments, result: result)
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
    } else if let button = container as? UIButton {
      var configuration = UIButton.Configuration.glass()
      configuration.cornerStyle = .capsule
      configuration.image = UIImage(systemName: "chevron.backward")
      configuration.preferredSymbolConfigurationForImage = .init(pointSize: 17, weight: .semibold)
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
    } else {
      container.accessibilityLabel = properties["label"] as? String
    }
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
    let symbols = ["house.fill", "calendar", "chart.bar.fill", "gearshape.fill"]
    controller.mode = .tabBar
    controller.traitOverrides.horizontalSizeClass = .compact
    controller.tabBarMinimizeBehavior = .never
    controller.tabs = zip(labels, symbols).enumerated().map { index, item in
      UITab(title: item.0, image: UIImage(systemName: item.1), identifier: String(index)) { _ in
        UIViewController()
      }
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
