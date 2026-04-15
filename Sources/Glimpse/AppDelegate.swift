import AppKit
import SwiftUI
import UserNotifications
import EventKit

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    private var statusItemManager: StatusItemManager?
    private let calendarService = CalendarService()
    private lazy var notificationScheduler = NotificationScheduler(store: calendarService.store)
    private var panel: NSPanel?
    private let contextMenu = NSMenu()
    private var refreshTimer: Timer?
    private var clickOutsideMonitor: Any?
    private var eventStoreChangedObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItemManager = StatusItemManager(calendarService: calendarService)

        statusItemManager?.button?.action = #selector(togglePanel)
        statusItemManager?.button?.target = self
        statusItemManager?.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])

        contextMenu.addItem(NSMenuItem(title: "Quit Glimpse", action: #selector(quitApp), keyEquivalent: "q"))

        UNUserNotificationCenter.current().delegate = self

        Task {
            await calendarService.requestAccess()
            await notificationScheduler.requestAuthorization()
            statusItemManager?.startUpdating()
            notificationScheduler.rescheduleAll(for: calendarService.timedEvents)
        }

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.calendarService.fetchTodayEvents()
                self.statusItemManager?.updateMenuBarText()
                self.notificationScheduler.rescheduleAll(for: self.calendarService.timedEvents)
            }
        }

        eventStoreChangedObserver = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: calendarService.store,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.calendarService.fetchTodayEvents()
                self.statusItemManager?.updateMenuBarText()
                self.notificationScheduler.rescheduleAll(for: self.calendarService.timedEvents)
            }
        }
    }

    @objc private func togglePanel() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            if let button = statusItemManager?.button {
                contextMenu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height), in: button)
            }
            return
        }

        if let panel = panel, panel.isVisible {
            closePanel()
        } else {
            showPanel()
        }
    }

    private func showPanel() {
        guard let button = statusItemManager?.button,
              let buttonWindow = button.window else { return }

        calendarService.fetchTodayEvents()
        statusItemManager?.updateMenuBarText()

        let hostingView = NSHostingView(rootView: EventListView(calendarService: calendarService))
        let contentSize = hostingView.fittingSize

        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: contentSize),
            styleMask: [.nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .statusBar
        panel.hasShadow = true
        panel.isMovable = false

        let visualEffect = NSVisualEffectView(frame: NSRect(origin: .zero, size: contentSize))
        visualEffect.material = .popover
        visualEffect.state = .active
        visualEffect.wantsLayer = true
        visualEffect.layer?.cornerRadius = 10
        visualEffect.layer?.masksToBounds = true

        hostingView.frame = visualEffect.bounds
        hostingView.autoresizingMask = [.width, .height]
        visualEffect.addSubview(hostingView)

        panel.contentView = visualEffect

        // Position flush below the status item button
        let buttonRect = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let panelX = buttonRect.midX - contentSize.width / 2
        let panelY = buttonRect.minY - contentSize.height
        panel.setFrameOrigin(NSPoint(x: panelX, y: panelY))

        panel.orderFrontRegardless()
        self.panel = panel

        clickOutsideMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.closePanel()
        }
    }

    private func closePanel() {
        panel?.orderOut(nil)
        panel = nil

        if let monitor = clickOutsideMonitor {
            NSEvent.removeMonitor(monitor)
            clickOutsideMonitor = nil
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping @Sendable () -> Void
    ) {
        let timestamp = response.notification.request.content.userInfo["eventStartDate"] as? TimeInterval
        Task { @MainActor in
            if let timestamp,
               let url = GoogleCalendarURL.dayView(for: Date(timeIntervalSince1970: timestamp)) {
                NSWorkspace.shared.open(url)
            } else if let url = GoogleCalendarURL.dayView(for: Date()) {
                NSWorkspace.shared.open(url)
            }
            completionHandler()
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        statusItemManager?.stopUpdating()
        refreshTimer?.invalidate()
        notificationScheduler.cancelAll()
        if let observer = eventStoreChangedObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        closePanel()
    }
}
