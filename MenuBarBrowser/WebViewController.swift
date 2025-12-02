import AppKit
import WebKit
import SwiftUI

private enum Layout {
    static let toolbarHeight: CGFloat = 40
    static let buttonWidth: CGFloat = 40
    static let narrowButtonWidth: CGFloat = 30
    static let buttonHeight: CGFloat = 24
    static let buttonSpacing: CGFloat = 10
    static let buttonVerticalOffset: CGFloat = 8
    static let urlFieldHeight: CGFloat = 24
    static let urlFieldVerticalOffset: CGFloat = 8
    static let cornerRadius: CGFloat = 8
    static let borderWidth: CGFloat = 1

    enum Spacing {
        static let left: CGFloat = 10
        static let betweenButtons: CGFloat = 35
        static let afterBackForward: CGFloat = 80
        static let afterBackOnly: CGFloat = 45
        static let afterForwardOnly: CGFloat = 45
        static let afterNone: CGFloat = 10
    }

    enum WidthAdjustment {
        static let bothButtons: CGFloat = 240
        static let oneButton: CGFloat = 205
        static let noButtons: CGFloat = 170
    }
}

private enum Colors {
    static let popoverBackgroundDark: [CGFloat] = [87.0/255.0, 87.0/255.0, 87.0/255.0, 1.0]
    static let popoverBackgroundLight: [CGFloat] = [1.0, 1.0, 1.0, 1.0]
    static let viewBackgroundDark: [CGFloat] = [40.0/255.0, 40.0/255.0, 40.0/255.0, 1.0]
    static let viewBackgroundLight: [CGFloat] = [1.0, 1.0, 1.0, 1.0]
}

private enum Animation {
    static let duration: TimeInterval = 0.3
    static let timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
}

private extension NSView {
    var isDarkMode: Bool {
        effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    func applyBackgroundColor(dark: [CGFloat], light: [CGFloat]) {
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return }
        let components = isDarkMode ? dark : light
        layer?.backgroundColor = CGColor(colorSpace: colorSpace, components: components)
    }
}

class PopoverBackgroundView: NSView {
    override var wantsUpdateLayer: Bool {
        return true
    }

    override func updateLayer() {
        super.updateLayer()
        applyBackgroundColor(dark: Colors.popoverBackgroundDark, light: Colors.popoverBackgroundLight)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}

class MouseBlockingView: NSView {
    override func mouseDown(with event: NSEvent) {
    }

    override func mouseUp(with event: NSEvent) {
    }

    override func mouseDragged(with event: NSEvent) {
    }

    override func mouseMoved(with event: NSEvent) {
    }

    override func rightMouseDown(with event: NSEvent) {
    }

    override func rightMouseUp(with event: NSEvent) {
    }

    override func scrollWheel(with event: NSEvent) {
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        return self
    }
}

class AppearanceAwareView: NSView {
    private var popoverBackgroundView: PopoverBackgroundView?

    override var wantsUpdateLayer: Bool {
        return true
    }

    override func updateLayer() {
        super.updateLayer()
        applyBackgroundColor(dark: Colors.viewBackgroundDark, light: Colors.viewBackgroundLight)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
        updatePopoverBackground()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updatePopoverBackground()
    }

    private func updatePopoverBackground() {
        guard let window = window,
              let frameView = window.contentView?.superview else {
            return
        }

        if popoverBackgroundView == nil {
            frameView.wantsLayer = true
            frameView.layer?.backgroundColor = NSColor.clear.cgColor

            let backgroundView = PopoverBackgroundView(frame: frameView.bounds)
            backgroundView.autoresizingMask = [.width, .height]
            frameView.addSubview(backgroundView, positioned: .below, relativeTo: frameView)
            popoverBackgroundView = backgroundView
        } else {
            popoverBackgroundView?.frame = frameView.bounds
        }
        popoverBackgroundView?.needsDisplay = true
    }
}

class PaddedTextFieldCell: NSTextFieldCell {
    var textInsets = NSEdgeInsets(top: 4, left: 8, bottom: 4, right: 8)

    private func applyInsets(to rect: NSRect) -> NSRect {
        var newRect = rect
        newRect.origin.x += textInsets.left
        newRect.origin.y += textInsets.top
        newRect.size.width -= (textInsets.left + textInsets.right)
        newRect.size.height -= (textInsets.top + textInsets.bottom)
        return newRect
    }

    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        let baseRect = super.drawingRect(forBounds: rect)
        return applyInsets(to: baseRect)
    }

    override func select(withFrame rect: NSRect, in controlView: NSView, editor textObj: NSText, delegate: Any?, start selStart: Int, length selLength: Int) {
        let insetRect = applyInsets(to: rect)
        super.select(withFrame: insetRect, in: controlView, editor: textObj, delegate: delegate, start: selStart, length: selLength)
    }

    override func edit(withFrame rect: NSRect, in controlView: NSView, editor textObj: NSText, delegate: Any?, event: NSEvent?) {
        let insetRect = applyInsets(to: rect)
        super.edit(withFrame: insetRect, in: controlView, editor: textObj, delegate: delegate, event: event)
    }
}

class RoundedTextField: NSTextField {
    override var wantsUpdateLayer: Bool {
        return true
    }

    private func setupPaddedCell() {
        let paddedCell = PaddedTextFieldCell()
        paddedCell.isEditable = true
        paddedCell.isSelectable = true
        paddedCell.isBezeled = false
        paddedCell.isBordered = false
        self.cell = paddedCell
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupPaddedCell()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupPaddedCell()
    }

    override func updateLayer() {
        super.updateLayer()
        layer?.backgroundColor = NSColor.controlColor.cgColor
        layer?.borderColor = NSColor.separatorColor.cgColor
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}

class WebViewController: NSViewController {
    private var webView: WKWebView!
    private var toolbar: NSView!
    private var urlTextField: NSTextField!
    private var backButton: NSButton!
    private var forwardButton: NSButton!
    private var refreshButton: NSButton!
    private var openInBrowserButton: NSButton!
    private var settingsButton: NSButton!
    private var settingsHostingView: NSHostingView<SettingsView>?
    private var webViewBlockingView: NSView?
    private var isShowingSettings = false
    private var userDefaultsObserver: NSObjectProtocol?

    private func createToolbarButton(
        frame: NSRect,
        systemSymbol: String,
        accessibilityDescription: String,
        action: Selector
    ) -> NSButton {
        let button = NSButton(frame: frame)
        setButtonImage(button, systemSymbol: systemSymbol, accessibilityDescription: accessibilityDescription)
        button.bezelStyle = .regularSquare
        button.target = self
        button.action = action
        button.isBordered = true
        button.appearance = nil
        return button
    }

    private func setButtonImage(_ button: NSButton, systemSymbol: String, accessibilityDescription: String) {
        if let image = NSImage(systemSymbolName: systemSymbol, accessibilityDescription: accessibilityDescription) {
            image.isTemplate = true
            button.image = image
        }
    }

    override func loadView() {
        view = AppearanceAwareView(frame: NSRect(x: 0, y: 0, width: Constants.Defaults.width, height: Constants.Defaults.height))
        view.wantsLayer = true
        view.appearance = nil

        setupToolbar()
        setupWebView()

        if let savedURL = UserDefaults.standard.string(forKey: Constants.UserDefaults.url), !savedURL.isEmpty {
            loadURL(savedURL)
            urlTextField.stringValue = savedURL
        } else {
            let defaultURL = Constants.Defaults.url
            loadURL(defaultURL)
            urlTextField.stringValue = defaultURL
            UserDefaults.standard.set(defaultURL, forKey: Constants.UserDefaults.url)
        }

        setupNavigationBarObserver()
        updateToolbarVisibility(animated: false)
    }

    private func setupToolbar() {
        toolbar = AppearanceAwareView(frame: NSRect(x: 0, y: view.bounds.height - Layout.toolbarHeight, width: view.bounds.width, height: Layout.toolbarHeight))
        toolbar.wantsLayer = true
        toolbar.autoresizingMask = [.width, .minYMargin]
        toolbar.appearance = nil

        backButton = createToolbarButton(
            frame: NSRect(x: Layout.Spacing.left, y: Layout.buttonVerticalOffset, width: Layout.narrowButtonWidth, height: Layout.buttonHeight),
            systemSymbol: "chevron.left",
            accessibilityDescription: NSLocalizedString("Back", comment: ""),
            action: #selector(goBack)
        )

        forwardButton = createToolbarButton(
            frame: NSRect(x: Layout.Spacing.betweenButtons + Layout.Spacing.left, y: Layout.buttonVerticalOffset, width: Layout.narrowButtonWidth, height: Layout.buttonHeight),
            systemSymbol: "chevron.right",
            accessibilityDescription: NSLocalizedString("Forward", comment: ""),
            action: #selector(goForward)
        )

        urlTextField = RoundedTextField(frame: NSRect(x: Layout.Spacing.afterBackForward, y: Layout.urlFieldVerticalOffset, width: view.bounds.width - Layout.WidthAdjustment.bothButtons, height: Layout.urlFieldHeight))
        urlTextField.placeholderString = NSLocalizedString("Enter URL...", comment: "")
        urlTextField.target = self
        urlTextField.action = #selector(urlTextFieldChanged)
        urlTextField.autoresizingMask = [.width]
        urlTextField.focusRingType = .none
        urlTextField.textColor = .labelColor
        urlTextField.drawsBackground = false
        urlTextField.isBordered = false
        urlTextField.wantsLayer = true
        urlTextField.layer?.cornerRadius = Layout.cornerRadius
        urlTextField.layer?.borderWidth = Layout.borderWidth
        urlTextField.usesSingleLineMode = true
        urlTextField.lineBreakMode = .byClipping
        urlTextField.cell?.wraps = false
        urlTextField.cell?.isScrollable = true

        refreshButton = createToolbarButton(
            frame: NSRect(x: view.bounds.width - 150, y: Layout.buttonVerticalOffset, width: Layout.buttonWidth, height: Layout.buttonHeight),
            systemSymbol: "arrow.clockwise",
            accessibilityDescription: NSLocalizedString("Refresh", comment: ""),
            action: #selector(refreshWebView)
        )
        refreshButton.autoresizingMask = [.minXMargin]

        openInBrowserButton = createToolbarButton(
            frame: NSRect(x: view.bounds.width - 100, y: Layout.buttonVerticalOffset, width: Layout.buttonWidth, height: Layout.buttonHeight),
            systemSymbol: "safari",
            accessibilityDescription: NSLocalizedString("Open in Browser", comment: ""),
            action: #selector(openInDefaultBrowser)
        )
        openInBrowserButton.autoresizingMask = [.minXMargin]

        settingsButton = createToolbarButton(
            frame: NSRect(x: view.bounds.width - 50, y: Layout.buttonVerticalOffset, width: Layout.buttonWidth, height: Layout.buttonHeight),
            systemSymbol: "gear",
            accessibilityDescription: NSLocalizedString("Settings", comment: ""),
            action: #selector(openSettings)
        )
        settingsButton.autoresizingMask = [.minXMargin]

        toolbar.addSubview(backButton)
        toolbar.addSubview(forwardButton)
        toolbar.addSubview(urlTextField)
        toolbar.addSubview(refreshButton)
        toolbar.addSubview(openInBrowserButton)
        toolbar.addSubview(settingsButton)
        view.addSubview(toolbar)
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()

        config.preferences.javaScriptCanOpenWindowsAutomatically = true

        webView = WKWebView(frame: NSRect(x: 0, y: 0, width: view.bounds.width, height: view.bounds.height - Layout.toolbarHeight), configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true

        view.addSubview(webView, positioned: .below, relativeTo: toolbar)
        
        updateNavigationButtons()
    }

    @objc private func urlTextFieldChanged() {
        let urlString = urlTextField.stringValue
        UserDefaults.standard.set(urlString, forKey: Constants.UserDefaults.url)
        loadURL(urlString)
    }

    @objc private func goBack() {
        if webView.canGoBack {
            webView.goBack()
        }
    }

    @objc private func goForward() {
        if webView.canGoForward {
            webView.goForward()
        }
    }

    @objc private func refreshWebView() {
        webView.reload()
    }

    @objc private func openInDefaultBrowser() {
        if let url = webView.url {
            NSWorkspace.shared.open(url)
        } else if let urlString = urlTextField.stringValue.isEmpty ? nil : urlTextField.stringValue,
                  let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
    }

    func refreshPage() {
        webView?.reload()
    }

    @objc func openSettings() {
        toggleSettingsView()
    }

    private func toggleSettingsView() {
        if isShowingSettings {
            if let settingsView = settingsHostingView {
                NSAnimationContext.runAnimationGroup({ context in
                    context.duration = Animation.duration
                    context.timingFunction = Animation.timingFunction
                    settingsView.animator().alphaValue = 0
                    self.webViewBlockingView?.animator().alphaValue = 0
                }, completionHandler: {
                    settingsView.removeFromSuperview()
                    self.settingsHostingView = nil
                    self.webViewBlockingView?.removeFromSuperview()
                    self.webViewBlockingView = nil
                    self.updateToolbarForWebView()
                })
            }
            isShowingSettings = false
        } else {
            if webViewBlockingView == nil {
                let blockingView = MouseBlockingView(frame: view.bounds)
                blockingView.autoresizingMask = [.width, .height]
                blockingView.wantsLayer = true
                blockingView.layer?.backgroundColor = NSColor.clear.cgColor
                blockingView.alphaValue = 0

                view.addSubview(blockingView, positioned: .above, relativeTo: webView)
                webViewBlockingView = blockingView
            }

            if settingsHostingView == nil {
                let settingsView = SettingsView()
                let hostingView = NSHostingView(rootView: settingsView)
                hostingView.frame = view.bounds
                hostingView.autoresizingMask = [.width, .height]
                hostingView.alphaValue = 0

                hostingView.layer?.backgroundColor = NSColor.clear.cgColor
                hostingView.wantsLayer = true

                view.addSubview(hostingView, positioned: .above, relativeTo: webViewBlockingView)
                settingsHostingView = hostingView
            }

            NSAnimationContext.runAnimationGroup({ context in
                context.duration = Animation.duration
                context.timingFunction = Animation.timingFunction
                self.webViewBlockingView?.animator().alphaValue = 1
                self.settingsHostingView?.animator().alphaValue = 1
            }, completionHandler: {
                self.updateToolbarForSettings()
            })

            isShowingSettings = true
        }
    }

    private func updateToolbarForSettings() {
        setButtonImage(settingsButton, systemSymbol: "xmark", accessibilityDescription: NSLocalizedString("Close Settings", comment: ""))
    }

    private func updateToolbarForWebView() {
        setButtonImage(settingsButton, systemSymbol: "gear", accessibilityDescription: NSLocalizedString("Settings", comment: ""))
    }

    private func loadURL(_ urlString: String) {
        guard !urlString.isEmpty else { return }

        var finalURLString = urlString
        if !urlString.lowercased().hasPrefix("http://") && !urlString.lowercased().hasPrefix("https://") {
            finalURLString = "https://" + urlString
        }

        if let url = URL(string: finalURLString) {
            let request = URLRequest(url: url)
            webView.load(request)
        }
    }

    private func updateToolbarAppearance() {
        urlTextField?.textColor = NSColor.labelColor
        urlTextField?.needsDisplay = true

        let buttons = [backButton, forwardButton, refreshButton, openInBrowserButton, settingsButton]
        for button in buttons {
            button?.needsDisplay = true
        }

        toolbar?.needsDisplay = true
    }

    private func updateNavigationButtons() {
        let canGoBack = webView.canGoBack
        let canGoForward = webView.canGoForward
        
        backButton.isEnabled = canGoBack
        backButton.isHidden = !canGoBack
        
        forwardButton.isEnabled = canGoForward
        forwardButton.isHidden = !canGoForward
        
        updateURLFieldPosition()
    }
    
    private func updateURLFieldPosition() {
        let showBack = !backButton.isHidden
        let showForward = !forwardButton.isHidden

        let urlFieldX: CGFloat
        let widthAdjustment: CGFloat

        switch (showBack, showForward) {
        case (true, true):
            backButton.frame = NSRect(x: Layout.Spacing.left, y: Layout.buttonVerticalOffset, width: Layout.narrowButtonWidth, height: Layout.buttonHeight)
            forwardButton.frame = NSRect(x: Layout.Spacing.betweenButtons + Layout.Spacing.left, y: Layout.buttonVerticalOffset, width: Layout.narrowButtonWidth, height: Layout.buttonHeight)
            urlFieldX = Layout.Spacing.afterBackForward
            widthAdjustment = Layout.WidthAdjustment.bothButtons

        case (true, false):
            backButton.frame = NSRect(x: Layout.Spacing.left, y: Layout.buttonVerticalOffset, width: Layout.narrowButtonWidth, height: Layout.buttonHeight)
            urlFieldX = Layout.Spacing.afterBackOnly
            widthAdjustment = Layout.WidthAdjustment.oneButton

        case (false, true):
            forwardButton.frame = NSRect(x: Layout.Spacing.left, y: Layout.buttonVerticalOffset, width: Layout.narrowButtonWidth, height: Layout.buttonHeight)
            urlFieldX = Layout.Spacing.afterForwardOnly
            widthAdjustment = Layout.WidthAdjustment.oneButton

        case (false, false):
            urlFieldX = Layout.Spacing.afterNone
            widthAdjustment = Layout.WidthAdjustment.noButtons
        }

        urlTextField.frame = NSRect(x: urlFieldX, y: Layout.urlFieldVerticalOffset, width: view.bounds.width - widthAdjustment, height: Layout.urlFieldHeight)
    }

    private func setupNavigationBarObserver() {
        userDefaultsObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateToolbarVisibility(animated: true)
        }
    }

    deinit {
        if let observer = userDefaultsObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    private func updateToolbarVisibility(animated: Bool) {
        let hideNavBar = UserDefaults.standard.bool(forKey: Constants.UserDefaults.hideNavigationBar)
        let targetAlpha: CGFloat = hideNavBar ? 0 : 1
        let webViewHeight = hideNavBar ? view.bounds.height : view.bounds.height - Layout.toolbarHeight

        if animated {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = Animation.duration
                context.timingFunction = Animation.timingFunction
                self.toolbar.animator().alphaValue = targetAlpha
                self.webView.animator().frame = NSRect(x: 0, y: 0, width: view.bounds.width, height: webViewHeight)
            })
        } else {
            toolbar.alphaValue = targetAlpha
            webView.frame = NSRect(x: 0, y: 0, width: view.bounds.width, height: webViewHeight)
        }
    }
}

extension WebViewController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let currentURL = webView.url?.absoluteString {
            urlTextField.stringValue = currentURL
            UserDefaults.standard.set(currentURL, forKey: Constants.UserDefaults.url)
        }
        updateNavigationButtons()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    }
}

extension WebViewController: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
        }
        return nil
    }
}
