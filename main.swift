import Cocoa
import Carbon

// "Russian – PC" layout. ("com.apple.keylayout.Russian" is the Mac variant.)
let russianID = "com.apple.keylayout.RussianWin"

// MARK: - Input source helpers

func sourceID(_ s: TISInputSource) -> String? {
    guard let p = TISGetInputSourceProperty(s, kTISPropertyInputSourceID) else { return nil }
    return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
}

func boolProp(_ s: TISInputSource, _ key: CFString) -> Bool {
    guard let p = TISGetInputSourceProperty(s, key) else { return false }
    return CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(p).takeUnretainedValue())
}

func sources(_ filter: [String: Any], includeAllInstalled: Bool) -> [TISInputSource] {
    (TISCreateInputSourceList(filter as CFDictionary, includeAllInstalled)?.takeRetainedValue() as? [TISInputSource]) ?? []
}

func russianSource() -> TISInputSource? {
    sources([kTISPropertyInputSourceID as String: russianID], includeAllInstalled: true).first
}

func russianEnabled() -> Bool {
    guard let r = russianSource() else { return false }
    return boolProp(r, kTISPropertyInputSourceIsEnabled)
}

func setRussian(_ on: Bool) {
    guard let r = russianSource() else { NSSound.beep(); return }
    if on {
        TISEnableInputSource(r)
        TISSelectInputSource(r)                       // start typing Russian right away
    } else {
        // Don't pull the layout out from under the cursor: switch to another keyboard first.
        if let cur = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(), sourceID(cur) == russianID {
            let others = sources([kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String,
                                  kTISPropertyInputSourceIsSelectCapable as String: true],
                                 includeAllInstalled: false)
            if let fallback = others.first(where: { sourceID($0) != russianID }) {
                TISSelectInputSource(fallback)
            }
        }
        TISDisableInputSource(r)
    }
}

// MARK: - Menu row: "Russian ............ [switch]"

/// A menu item view with a label and an NSSwitch. The whole row is the click target:
/// NSSwitch's own mouse tracking is unreliable inside NSMenu event tracking, so the row
/// swallows clicks and drives the switch itself.
final class SwitchRow: NSView {
    let label = NSTextField(labelWithString: "")
    let toggle = NSSwitch()
    var onClick: (() -> Void)?

    init(title: String) {
        super.init(frame: NSRect(x: 0, y: 0, width: 190, height: 30))
        autoresizingMask = [.width]

        label.stringValue = title
        label.font = .menuFont(ofSize: 0)
        label.sizeToFit()
        label.frame.origin = NSPoint(x: 14, y: ((bounds.height - label.frame.height) / 2).rounded())
        addSubview(label)

        toggle.controlSize = .small
        toggle.sizeToFit()                            // NSSwitch() starts with a zero frame
        toggle.frame.origin = NSPoint(x: bounds.width - toggle.frame.width - 14,
                                      y: ((bounds.height - toggle.frame.height) / 2).rounded())
        toggle.autoresizingMask = [.minXMargin]
        addSubview(toggle)

        setAccessibilityElement(true)
        setAccessibilityRole(.checkBox)
        setAccessibilityLabel(title)
    }

    required init?(coder: NSCoder) { fatalError() }

    var isOn: Bool {
        get { toggle.state == .on }
        set { toggle.state = newValue ? .on : .off; setAccessibilityValue(newValue) }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        frame.contains(point) ? self : nil            // keep clicks away from the switch
    }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {}
    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { onClick?() }
    }
    override func accessibilityPerformPress() -> Bool { onClick?(); return true }
}

// MARK: - App

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let row = SwitchRow(title: "Russian")
    var hotKey: EventHotKeyRef?

    func applicationDidFinishLaunching(_ n: Notification) {
        row.onClick = { [weak self] in self?.toggle() }
        let mi = NSMenuItem()
        mi.view = row
        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(mi)
        item.menu = menu
        item.button?.toolTip = "Russian keyboard"
        refresh()

        // Stay in sync when the layout is changed in System Settings.
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name(kTISNotifyEnabledKeyboardInputSourcesChanged as String),
            object: nil, queue: .main) { [weak self] _ in self?.refresh() }

        registerHotKey()
    }

    func menuWillOpen(_ menu: NSMenu) { refresh() }

    func refresh() {
        let on = russianEnabled()
        row.isOn = on
        item.button?.image = makeMenuBarIcon(on: on)
        item.button?.setAccessibilityLabel(on ? "Russian keyboard on" : "Russian keyboard off")
    }

    func toggle() {
        setRussian(!russianEnabled())
        refresh()
    }

    /// ⌃⌥R toggles Russian from anywhere (Carbon hot keys need no Accessibility permission).
    func registerHotKey() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, ud in
            let app = Unmanaged<App>.fromOpaque(ud!).takeUnretainedValue()
            DispatchQueue.main.async { app.toggle() }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
        RegisterEventHotKey(UInt32(kVK_ANSI_R), UInt32(controlKey | optionKey),
                            EventHotKeyID(signature: OSType(0x5255_5447), id: 1),   // 'RUTG'
                            GetApplicationEventTarget(), 0, &hotKey)
    }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
