import AppKit
import Foundation

// Custom window that is truly click-through
class ClickThroughWindow: NSWindow {
    override var acceptsFirstResponder: Bool { return false }
}

class ClockWindowController: NSWindowController, NSWindowDelegate, NSMenuDelegate {
    var clockLabel: NSTextField!
    var dateLabel: NSTextField!
    var timer: Timer?
    var mouseTrackingMonitor: Any?
    var statusBarItem: NSStatusItem?
    var statusBarMenu: NSMenu?
    var isHovered = false
    var baseAlpha: CGFloat = 0.7
    
    // Settings - using UserDefaults for persistence
    var transparency: CGFloat {
        get {
            let stored = UserDefaults.standard.double(forKey: "clockTransparency")
            return stored > 0 ? CGFloat(stored) : 0.7
        }
        set {
            UserDefaults.standard.set(Double(newValue), forKey: "clockTransparency")
            baseAlpha = newValue
            updateTransparency()
        }
    }
    
    var fontName: String {
        get {
            return UserDefaults.standard.string(forKey: "clockFontName") ?? "Helvetica Neue"
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "clockFontName")
            updateFont(name: newValue, size: fontSize)
        }
    }
    
    var fontSize: CGFloat {
        get {
            let stored = UserDefaults.standard.double(forKey: "clockFontSize")
            return stored > 0 ? CGFloat(stored) : 24
        }
        set {
            UserDefaults.standard.set(Double(newValue), forKey: "clockFontSize")
            updateFont(name: fontName, size: newValue)
        }
    }
    
    var fontColor: NSColor {
        get {
            if let colorData = UserDefaults.standard.data(forKey: "clockFontColor"),
               let color = try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSColor.self, from: colorData) {
                return color
            }
            return .white
        }
        set {
            if let colorData = try? NSKeyedArchiver.archivedData(withRootObject: newValue, requiringSecureCoding: false) {
                UserDefaults.standard.set(colorData, forKey: "clockFontColor")
                updateColor(newValue)
            }
        }
    }
    
    var selectedMonitorIndex: Int {
        get {
            let stored = UserDefaults.standard.integer(forKey: "clockMonitorIndex")
            // Validate that the stored index is still valid
            let screens = NSScreen.screens
            if stored >= 0 && stored < screens.count {
                return stored
            }
            // Default to main screen (index 0)
            return 0
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "clockMonitorIndex")
            positionWindow()
        }
    }
    
    var selectedScreen: NSScreen? {
        let screens = NSScreen.screens
        let index = selectedMonitorIndex
        if index >= 0 && index < screens.count {
            return screens[index]
        }
        return NSScreen.main
    }
    
    init() {
        // Calculate initial window size based on default font size
        // Use UserDefaults directly since we can't access computed properties before super.init
        let storedFontSize = UserDefaults.standard.double(forKey: "clockFontSize")
        let defaultFontSize = storedFontSize > 0 ? CGFloat(storedFontSize) : 24
        let initialHeight = defaultFontSize + (defaultFontSize * 0.7) + 24 // Time + Date + padding
        
        let window = ClickThroughWindow(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: initialHeight),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        window.backgroundColor = .clear
        window.isOpaque = false
        window.level = NSWindow.Level.floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.ignoresMouseEvents = true // True click-through
        
        super.init(window: window)
        
        window.delegate = self
        baseAlpha = transparency
        
        setupClockView()
        positionWindow()
        startTimer()
        setupMouseTracking()
        setupSettingsMenu()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func setupClockView() {
        guard let contentView = window?.contentView else { return }
        
        // Time label
        clockLabel = NSTextField(labelWithString: getCurrentTime())
        clockLabel.font = NSFont(name: fontName, size: fontSize) ?? NSFont.systemFont(ofSize: fontSize)
        clockLabel.textColor = fontColor
        clockLabel.alignment = .right
        clockLabel.backgroundColor = .clear
        clockLabel.isBezeled = false
        clockLabel.isBordered = false
        clockLabel.isEditable = false
        clockLabel.isSelectable = false
        
        // Date label
        dateLabel = NSTextField(labelWithString: getCurrentDate())
        let dateFontSize = fontSize * 0.7 // Slightly smaller than time
        dateLabel.font = NSFont(name: fontName, size: dateFontSize) ?? NSFont.systemFont(ofSize: dateFontSize)
        dateLabel.textColor = fontColor
        dateLabel.alignment = .right
        dateLabel.backgroundColor = .clear
        dateLabel.isBezeled = false
        dateLabel.isBordered = false
        dateLabel.isEditable = false
        dateLabel.isSelectable = false
        
        // Add shadow for better visibility to both labels
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.5)
        shadow.shadowOffset = NSSize(width: 1, height: -1)
        shadow.shadowBlurRadius = 3
        clockLabel.shadow = shadow
        dateLabel.shadow = shadow
        
        clockLabel.translatesAutoresizingMaskIntoConstraints = false
        dateLabel.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(clockLabel)
        contentView.addSubview(dateLabel)
        
        NSLayoutConstraint.activate([
            // Time label - positioned above date, allow natural height
            clockLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            clockLabel.bottomAnchor.constraint(equalTo: dateLabel.topAnchor, constant: -4),
            clockLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 150),
            clockLabel.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: 10),
            
            // Date label - anchored to bottom, fixed position
            dateLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -10),
            dateLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -10),
            dateLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 150)
        ])
        
        // Ensure time label doesn't compress, allow it to grow
        clockLabel.setContentHuggingPriority(.defaultLow, for: .vertical)
        clockLabel.setContentCompressionResistancePriority(.required, for: .vertical)
        
        updateTransparency()
        updateColor(fontColor)
    }
    
    func calculateRequiredWindowHeight() -> CGFloat {
        // Calculate required height based on font sizes
        let timeHeight = fontSize + 10 // Font size + padding
        let dateHeight = (fontSize * 0.7) + 10 // Date font size + padding
        let spacing: CGFloat = 4 // Space between time and date
        let padding: CGFloat = 20 // Top and bottom padding
        return timeHeight + dateHeight + spacing + padding
    }
    
    func positionWindow() {
        guard let window = window, let screen = selectedScreen else { return }
        
        let screenRect = screen.visibleFrame
        let windowWidth: CGFloat = 200
        // Dynamic height based on font size
        let windowHeight = calculateRequiredWindowHeight()
        
        // Move left (reduce from edge) and up (increase Y)
        let x = screenRect.maxX - windowWidth - 30  // 30px from right instead of 10px
        let y = screenRect.minY + 30  // 30px from bottom instead of 10px
        
        window.setFrame(NSRect(x: x, y: y, width: windowWidth, height: windowHeight), display: true)
        window.orderFront(nil)
    }
    
    func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateClock()
        }
        updateClock()
    }
    
    func updateClock() {
        clockLabel?.stringValue = getCurrentTime()
        dateLabel?.stringValue = getCurrentDate()
    }
    
    func getCurrentTime() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: Date())
    }
    
    func getCurrentDate() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM" // e.g., "15 Dec"
        return formatter.string(from: Date())
    }
    
    func setupMouseTracking() {
        // Use global event monitor to track mouse position even with click-through window
        mouseTrackingMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            self?.checkMousePosition(event)
        }
        
        // Also monitor local events for when app is active
        NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            self?.checkMousePosition(event)
            return event
        }
    }
    
    func checkMousePosition(_ event: NSEvent) {
        guard let window = window else { return }
        
        let mouseLocation = NSEvent.mouseLocation
        let windowFrame = window.frame
        
        // Both mouseLocation and windowFrame use screen coordinates (bottom-left origin)
        let isInside = mouseLocation.x >= windowFrame.minX &&
                       mouseLocation.x <= windowFrame.maxX &&
                       mouseLocation.y >= windowFrame.minY &&
                       mouseLocation.y <= windowFrame.maxY
        
        if isInside && !isHovered {
            handleMouseEntered()
        } else if !isInside && isHovered {
            handleMouseExited()
        }
    }
    
    func handleMouseEntered() {
        isHovered = true
        animateTransparency(to: baseAlpha * 0.3)
    }
    
    func handleMouseExited() {
        isHovered = false
        animateTransparency(to: baseAlpha)
    }
    
    func animateTransparency(to alpha: CGFloat) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
            context.allowsImplicitAnimation = true
            window?.alphaValue = alpha
        }
    }
    
    func updateTransparency() {
        window?.alphaValue = isHovered ? baseAlpha * 0.3 : baseAlpha
    }
    
    func updateFont(name: String, size: CGFloat) {
        clockLabel?.font = NSFont(name: name, size: size) ?? NSFont.systemFont(ofSize: size)
        let dateFontSize = size * 0.7
        dateLabel?.font = NSFont(name: name, size: dateFontSize) ?? NSFont.systemFont(ofSize: dateFontSize)
        
        // Update window size to accommodate new font size
        // Store current window frame
        guard let window = window else { return }
        
        let currentFrame = window.frame
        let newHeight = calculateRequiredWindowHeight()
        
        // Adjust Y position to keep bottom aligned when height changes
        let heightDiff = newHeight - currentFrame.height
        let newY = currentFrame.minY - heightDiff // Move up by the difference
        
        window.setFrame(NSRect(
            x: currentFrame.minX,
            y: newY,
            width: currentFrame.width,
            height: newHeight
        ), display: true)
    }
    
    func updateColor(_ color: NSColor) {
        clockLabel?.textColor = color
        dateLabel?.textColor = color
    }
    
    func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        
        // Transparency
        let transparencyItem = NSMenuItem(title: "Transparency", action: nil, keyEquivalent: "")
        let transparencyMenu = NSMenu()
        for value in stride(from: 0.1, through: 1.0, by: 0.1) {
            let item = NSMenuItem(title: String(format: "%.0f%%", value * 100), action: #selector(setTransparency(_:)), keyEquivalent: "")
            item.representedObject = value
            item.target = self
            item.isEnabled = true
            if abs(value - transparency) < 0.05 {
                item.state = .on
            }
            transparencyMenu.addItem(item)
        }
        transparencyItem.submenu = transparencyMenu
        menu.addItem(transparencyItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Font Size
        let fontSizeItem = NSMenuItem(title: "Font Size", action: nil, keyEquivalent: "")
        let fontSizeMenu = NSMenu()
        for size in [12, 16, 20, 24, 28, 32, 36, 40, 48, 56, 64] {
            let item = NSMenuItem(title: "\(size)pt", action: #selector(setFontSize(_:)), keyEquivalent: "")
            item.representedObject = size
            item.target = self
            item.isEnabled = true
            if abs(size - Int(fontSize)) < 1 {
                item.state = .on
            }
            fontSizeMenu.addItem(item)
        }
        fontSizeItem.submenu = fontSizeMenu
        menu.addItem(fontSizeItem)
        
        // Font Family
        let fontFamilyItem = NSMenuItem(title: "Font", action: nil, keyEquivalent: "")
        let fontFamilyMenu = NSMenu()
        let fonts = ["Helvetica Neue", "Arial", "Times New Roman", "Courier New", "Menlo", "Monaco", "SF Mono", "Helvetica", "Verdana", "Georgia"]
        for font in fonts {
            let item = NSMenuItem(title: font, action: #selector(setFontName(_:)), keyEquivalent: "")
            item.representedObject = font
            item.target = self
            item.isEnabled = true
            if font == fontName {
                item.state = .on
            }
            fontFamilyMenu.addItem(item)
        }
        fontFamilyItem.submenu = fontFamilyMenu
        menu.addItem(fontFamilyItem)
        
        // Color
        let colorItem = NSMenuItem(title: "Color...", action: #selector(pickColor), keyEquivalent: "")
        colorItem.target = self
        colorItem.isEnabled = true
        menu.addItem(colorItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Monitor Selection
        let monitorItem = NSMenuItem(title: "Display On", action: nil, keyEquivalent: "")
        let monitorMenu = NSMenu()
        let screens = NSScreen.screens
        for (index, screen) in screens.enumerated() {
            var title = "Monitor \(index + 1)"
            let localizedName = screen.localizedName
            if !localizedName.isEmpty {
                title = localizedName
            } else if screen == NSScreen.main {
                title = "Main Display"
            }
            
            let item = NSMenuItem(title: title, action: #selector(setMonitor(_:)), keyEquivalent: "")
            item.representedObject = index
            item.target = self
            item.isEnabled = true
            if index == selectedMonitorIndex {
                item.state = .on
            }
            monitorMenu.addItem(item)
        }
        monitorItem.submenu = monitorMenu
        menu.addItem(monitorItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit
        let quitItem = NSMenuItem(title: "Quit Clock Overlay", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        quitItem.isEnabled = true
        menu.addItem(quitItem)
        
        return menu
    }
    
    func createClockIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18))
        image.lockFocus()
        
        // Draw a nicer clock icon with filled circle
        let rect = NSRect(x: 2, y: 2, width: 14, height: 14)
        
        // Draw filled circle background
        let circlePath = NSBezierPath(ovalIn: rect)
        NSColor.controlTextColor.setFill()
        circlePath.fill()
        
        // Draw white circle inside for contrast
        let innerRect = NSRect(x: 3.5, y: 3.5, width: 11, height: 11)
        let innerPath = NSBezierPath(ovalIn: innerRect)
        NSColor.white.setFill()
        innerPath.fill()
        
        // Draw clock center dot
        let center = NSPoint(x: 9, y: 9)
        let centerDot = NSBezierPath(ovalIn: NSRect(x: center.x - 0.5, y: center.y - 0.5, width: 1, height: 1))
        NSColor.controlTextColor.setFill()
        centerDot.fill()
        
        // Draw hour hand (shorter, thicker) - pointing to 3
        let hourPath = NSBezierPath()
        hourPath.move(to: center)
        hourPath.line(to: NSPoint(x: center.x + 3, y: center.y))
        NSColor.controlTextColor.setStroke()
        hourPath.lineWidth = 2
        hourPath.stroke()
        
        // Draw minute hand (longer, thinner) - pointing to 12
        let minutePath = NSBezierPath()
        minutePath.move(to: center)
        minutePath.line(to: NSPoint(x: center.x, y: center.y + 4))
        NSColor.controlTextColor.setStroke()
        minutePath.lineWidth = 1.5
        minutePath.stroke()
        
        image.unlockFocus()
        image.isTemplate = true
        return image
    }
    
    func setupSettingsMenu() {
        // Ensure this runs on main thread
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in
                self?.setupSettingsMenu()
            }
            return
        }
        
        // Only create status bar item if it doesn't exist
        if statusBarItem == nil {
            let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            
            // IMPORTANT: Store in a property to retain it
            self.statusBarItem = statusItem
            
            guard let button = statusItem.button else {
                print("Error: Could not get status bar button")
                return
            }
            
            // Try to use system symbol first
            var iconSet = false
            if #available(macOS 11.0, *) {
                if let image = NSImage(systemSymbolName: "clock", accessibilityDescription: "Clock Overlay") {
                    image.isTemplate = true
                    image.size = NSSize(width: 18, height: 18)
                    button.image = image
                    iconSet = true
                }
            }
            
            // Fallback to custom icon
            if !iconSet {
                button.image = createClockIcon()
            }
            
            // Ensure button is visible and clickable
            button.isHidden = false
            button.appearsDisabled = false
        }
        
        // Always update the menu (even if status bar item already exists)
        statusBarMenu = buildMenu()
        if let button = statusBarItem?.button {
            // Use action to show menu manually instead of setting button.menu
            // This ensures the menu always shows when clicked
            button.action = #selector(statusBarButtonClicked(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }
    
    @objc func statusBarButtonClicked(_ sender: NSStatusBarButton) {
        // Show the menu manually
        if let menu = statusBarMenu {
            // Calculate position - show menu below the button
            let menuLocation = NSPoint(x: 0, y: sender.bounds.height + 2)
            menu.popUp(positioning: nil, at: menuLocation, in: sender)
        } else {
            // Fallback: build menu on demand
            let menu = buildMenu()
            statusBarMenu = menu
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height + 2), in: sender)
        }
    }
    
    @objc func setTransparency(_ sender: NSMenuItem) {
        if let value = sender.representedObject as? CGFloat {
            transparency = value
            refreshMenu()
        }
    }
    
    @objc func setFontSize(_ sender: NSMenuItem) {
        if let size = sender.representedObject as? Int {
            fontSize = CGFloat(size)
            refreshMenu()
        }
    }
    
    @objc func setFontName(_ sender: NSMenuItem) {
        if let name = sender.representedObject as? String {
            fontName = name
            refreshMenu()
        }
    }
    
    func refreshMenu() {
        // Rebuild menu to update checkmarks
        statusBarMenu = buildMenu()
    }
    
    @objc func pickColor() {
        let colorPanel = NSColorPanel.shared
        colorPanel.setTarget(self)
        colorPanel.setAction(#selector(colorChanged(_:)))
        colorPanel.color = fontColor
        colorPanel.orderFront(nil)
    }
    
    @objc func colorChanged(_ sender: NSColorPanel) {
        fontColor = sender.color
    }
    
    @objc func setMonitor(_ sender: NSMenuItem) {
        if let index = sender.representedObject as? Int {
            selectedMonitorIndex = index
            refreshMenu()
        }
    }
    
    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
    
    func windowWillClose(_ notification: Notification) {
        timer?.invalidate()
        if let monitor = mouseTrackingMonitor {
            NSEvent.removeMonitor(monitor)
        }
        NSApplication.shared.terminate(nil)
    }
    
    deinit {
        if let monitor = mouseTrackingMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
}

class ClockAppDelegate: NSObject, NSApplicationDelegate {
    var windowController: ClockWindowController!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Set activation policy
        NSApp.setActivationPolicy(.accessory)
        
        // Create window controller
        windowController = ClockWindowController()
        windowController.showWindow(nil)
        
        // Ensure status bar item appears - sometimes needs a slight delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            // Force status bar item creation if it wasn't created
            if self?.windowController.statusBarItem == nil {
                self?.windowController.setupSettingsMenu()
            }
        }
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
}

let app = NSApplication.shared
let delegate = ClockAppDelegate()
app.delegate = delegate
app.run()

