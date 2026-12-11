// K3n0sOS · instalador para macOS Apple Silicon
// Ventana de progreso: ejecuta k3n0s-install.sh y muestra lo que ocurre.
// K3n0sOS · Maxasum D.Hollow

import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private var statusLabel: NSTextField!
    private var bar: NSProgressIndicator!
    private var logView: NSTextView!
    private var primary: NSButton!
    private var secondary: NSButton!

    private var task: Process?
    private var buffer = ""
    private var finished = false
    private var total = 0

    private var runtime: String {
        let base = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/K3n0sOS")
        return base.appendingPathComponent("runtime/UTM.app").path
    }
    private var vmPath: String {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("K3n0sOS/K3n0sOS.utm").path
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        buildWindow()
        if ProcessInfo.processInfo.machineHardwareName != "arm64" {
            statusLabel.stringValue = "K3n0sOS necesita un Mac con Apple Silicon."
            log("Este instalador solo funciona en M1 o superior.")
            return
        }
        start()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }

    // MARK: - Ventana

    private func buildWindow() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 380),
                          styleMask: [.titled, .closable, .miniaturizable],
                          backing: .buffered, defer: false)
        window.title = "K3n0sOS"
        window.center()
        window.isReleasedWhenClosed = false

        let content = NSView(frame: window.contentLayoutRect)
        content.autoresizingMask = [.width, .height]

        let title = NSTextField(labelWithString: "K3n0sOS")
        title.font = .systemFont(ofSize: 30, weight: .semibold)
        title.frame = NSRect(x: 28, y: 318, width: 460, height: 36)

        let sub = NSTextField(labelWithString: "Arch Linux con Hyprland, listo para usar.")
        sub.font = .systemFont(ofSize: 13)
        sub.textColor = .secondaryLabelColor
        sub.frame = NSRect(x: 30, y: 296, width: 460, height: 18)

        statusLabel = NSTextField(labelWithString: "Preparando…")
        statusLabel.font = .systemFont(ofSize: 13, weight: .medium)
        statusLabel.frame = NSRect(x: 30, y: 266, width: 460, height: 18)

        bar = NSProgressIndicator(frame: NSRect(x: 30, y: 238, width: 460, height: 16))
        bar.style = .bar
        bar.isIndeterminate = true
        bar.minValue = 0
        bar.maxValue = 1
        bar.startAnimation(nil)

        let scroll = NSScrollView(frame: NSRect(x: 30, y: 66, width: 460, height: 156))
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.drawsBackground = false

        logView = NSTextView(frame: scroll.bounds)
        logView.isEditable = false
        logView.drawsBackground = false
        logView.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        logView.textColor = .secondaryLabelColor
        logView.textContainerInset = NSSize(width: 0, height: 2)
        scroll.documentView = logView

        primary = NSButton(title: "Abrir escritorio", target: self, action: #selector(primaryAction))
        primary.bezelStyle = .rounded
        primary.keyEquivalent = "\r"
        primary.frame = NSRect(x: 340, y: 22, width: 150, height: 32)
        primary.isEnabled = false

        secondary = NSButton(title: "Cerrar", target: self, action: #selector(NSApplication.terminate(_:)))
        secondary.bezelStyle = .rounded
        secondary.frame = NSRect(x: 250, y: 22, width: 84, height: 32)

        for v in [title, sub, statusLabel, bar, scroll, primary, secondary] as [NSView] {
            content.addSubview(v)
        }
        window.contentView = content
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func log(_ line: String) {
        logView.string += line + "\n"
        logView.scrollToEndOfDocument(nil)
    }

    // MARK: - Instalación

    private func start() {
        guard let script = Bundle.main.path(forResource: "k3n0s-install", ofType: "sh") else {
            statusLabel.stringValue = "Falta el instalador dentro de la app."
            return
        }
        primary.isEnabled = false
        primary.title = "Abrir escritorio"
        finished = false
        statusLabel.stringValue = "Preparando…"
        bar.isIndeterminate = true
        bar.startAnimation(nil)

        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/bash")
        p.arguments = [script, "--yes"]
        p.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        var env = ProcessInfo.processInfo.environment
        env["K3N0S_GUI"] = "1"
        p.environment = env

        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe

        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            DispatchQueue.main.async { self?.consume(text) }
        }
        p.terminationHandler = { [weak self] proc in
            DispatchQueue.main.async { self?.ended(status: proc.terminationStatus) }
        }

        do {
            try p.run()
            task = p
        } catch {
            statusLabel.stringValue = "No pude arrancar el instalador."
            log(error.localizedDescription)
        }
    }

    private func consume(_ text: String) {
        buffer += text
        while let idx = buffer.firstIndex(of: "\n") {
            let line = String(buffer[buffer.startIndex..<idx]).trimmingCharacters(in: .whitespaces)
            buffer = String(buffer[buffer.index(after: idx)...])
            handle(line: line)
        }
    }

    private func handle(line: String) {
        if line.isEmpty { return }
        if line.hasPrefix("== ") {
            statusLabel.stringValue = String(line.dropFirst(3))
            if bar.isIndeterminate == false { bar.isIndeterminate = true; bar.startAnimation(nil) }
            log(line)
            return
        }
        if line.hasPrefix("PROGRESS ") {
            let parts = line.split(separator: " ")
            if parts.count == 3, let done = Double(parts[1]), let all = Double(parts[2]), all > 0 {
                bar.isIndeterminate = false
                bar.stopAnimation(nil)
                bar.maxValue = all
                bar.doubleValue = min(done, all)
            }
            return
        }
        log(line)
    }

    private func ended(status: Int32) {
        task = nil
        bar.isIndeterminate = false
        bar.stopAnimation(nil)
        if status == 0 {
            finished = true
            bar.doubleValue = bar.maxValue
            statusLabel.stringValue = "Todo listo. Tu escritorio está arrancando."
            primary.title = "Ver el escritorio"
            primary.isEnabled = true
            log("")
            log("K3n0sOS · Maxasum D.Hollow")
        } else {
            statusLabel.stringValue = "La instalación no terminó bien."
            primary.title = "Reintentar"
            primary.isEnabled = true
        }
    }

    @objc private func primaryAction() {
        if finished {
            let candidates = ["/Applications/UTM.app", runtime]
            let app = candidates.first { FileManager.default.fileExists(atPath: $0) } ?? runtime
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: app),
                                              configuration: NSWorkspace.OpenConfiguration()) { _, _ in }
            NSApp.terminate(nil)
        } else {
            log("")
            start()
        }
    }
}

extension ProcessInfo {
    var machineHardwareName: String {
        var sys = utsname()
        uname(&sys)
        return withUnsafePointer(to: &sys.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
