import Cocoa
import ServiceManagement

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var selectionObserver: SelectionObserver?
    private var startAtLoginMenuItem: NSMenuItem?
    private var armCopyMenuItem: NSMenuItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Start observing text selection (runs in degraded mode without permission)
        selectionObserver = SelectionObserver()

        // Create the status item in the system menu bar
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            // Using a system symbol for the icon
            button.image = NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: "SelectToCopy")
        }
        
        constructMenu()

        // Check for accessibility permissions
        checkAccessibilityPermissions()
    }

    func constructMenu() {
        let menu = NSMenu()
        
        menu.addItem(NSMenuItem(title: "选中复制已运行", action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        let armCopyItem = NSMenuItem(
            title: "按一下 Ctrl，选中后复制",
            action: #selector(toggleArmCopyMode),
            keyEquivalent: ""
        )
        armCopyItem.target = self
        menu.addItem(armCopyItem)
        armCopyMenuItem = armCopyItem
        menu.addItem(NSMenuItem.separator())
        let startAtLoginItem = NSMenuItem(
            title: "开机自动启动",
            action: #selector(toggleStartAtLogin),
            keyEquivalent: ""
        )
        startAtLoginItem.target = self
        menu.addItem(startAtLoginItem)
        startAtLoginMenuItem = startAtLoginItem
        menu.addItem(NSMenuItem(title: "检查辅助功能权限", action: #selector(checkPermissions), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "退出选中复制", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        
        statusItem?.menu = menu
        refreshArmCopyModeState()
        refreshStartAtLoginState()
    }

    @objc private func toggleArmCopyMode() {
        guard let selectionObserver else { return }
        selectionObserver.armCopyModeEnabled.toggle()
        refreshArmCopyModeState()
    }

    private func refreshArmCopyModeState() {
        armCopyMenuItem?.state = selectionObserver?.armCopyModeEnabled == true ? .on : .off
    }

    @objc private func toggleStartAtLogin() {
        guard #available(macOS 13.0, *) else {
            let alert = NSAlert()
            alert.messageText = "不支持开机启动"
            alert.informativeText = "这个选项需要 macOS 13 或更新版本。"
            alert.alertStyle = .warning
            alert.runModal()
            return
        }

        do {
            let service = SMAppService.mainApp
            switch service.status {
            case .enabled:
                try service.unregister()
            case .notRegistered, .requiresApproval, .notFound:
                try service.register()
            @unknown default:
                try service.register()
            }
            refreshStartAtLoginState()
        } catch {
            print("[AppDelegate] Failed to update start-at-login setting: \(error.localizedDescription)")
            let alert = NSAlert()
            alert.messageText = "无法更新开机启动"
            alert.informativeText = "macOS 无法修改这个 App 的登录项设置。请确认你是从“应用程序”里运行，并在系统提示时允许后台登录项。"
            alert.alertStyle = .warning
            alert.runModal()
        }
    }

    private func refreshStartAtLoginState() {
        guard let startAtLoginMenuItem else { return }
        guard #available(macOS 13.0, *) else {
            startAtLoginMenuItem.state = .off
            startAtLoginMenuItem.isEnabled = false
            return
        }

        let service = SMAppService.mainApp
        startAtLoginMenuItem.isEnabled = true
        startAtLoginMenuItem.state = service.status == .enabled ? .on : .off
    }

    @objc func checkPermissions() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let accessEnabled = AXIsProcessTrustedWithOptions(options as CFDictionary)
        
        if !accessEnabled {
            print("[AppDelegate] Accessibility permission is not granted")
            let alert = NSAlert()
            alert.messageText = "需要辅助功能权限"
            alert.informativeText = "选中复制需要辅助功能权限来读取当前选中的文本。请在“系统设置 > 隐私与安全性 > 辅助功能”里启用它。"
            alert.alertStyle = .warning
            alert.addButton(withTitle: "打开系统设置")
            alert.addButton(withTitle: "取消")
            
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                    NSWorkspace.shared.open(url)
                }
            }
        } else {
            selectionObserver?.refreshObservationForCurrentApp()
            let alert = NSAlert()
            alert.messageText = "辅助功能权限已开启"
            alert.informativeText = "选中复制已经拥有所需权限。"
            alert.alertStyle = .informational
            alert.runModal()
        }
    }
    
    private func checkAccessibilityPermissions() {
        // Just check without prompting on startup to avoid annoying the user
        let accessEnabled = AXIsProcessTrusted()
        if !accessEnabled {
            print("[AppDelegate] Warning: Accessibility permissions not granted. App will run with limited functionality.")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                let alert = NSAlert()
                alert.messageText = "为选中复制开启辅助功能"
                alert.informativeText = "在“系统设置 > 隐私与安全性 > 辅助功能”中开启权限后，选中复制才能读取选中的文本。"
                alert.alertStyle = .warning
                alert.addButton(withTitle: "打开系统设置")
                alert.addButton(withTitle: "稍后")

                let response = alert.runModal()
                if response == .alertFirstButtonReturn,
                   let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                    NSWorkspace.shared.open(url)
                }
            }
        }
    }
}
