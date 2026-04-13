import AppKit
import SwiftUI

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItemManager: StatusItemManager?
    private let calendarService = CalendarService()
    private let popover = NSPopover()
    private var refreshTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItemManager = StatusItemManager(calendarService: calendarService)

        popover.contentSize = NSSize(width: 360, height: 200)
        popover.behavior = .transient
        popover.delegate = self
        popover.contentViewController = NSHostingController(
            rootView: EventListView(calendarService: calendarService)
        )

        statusItemManager?.button?.action = #selector(togglePopover)
        statusItemManager?.button?.target = self

        Task {
            await calendarService.requestAccess()
            statusItemManager?.startUpdating()
        }

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.calendarService.fetchTodayEvents()
                self?.statusItemManager?.updateMenuBarText()
            }
        }
    }

    @objc private func togglePopover() {
        guard let button = statusItemManager?.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            calendarService.fetchTodayEvents()
            statusItemManager?.updateMenuBarText()

            popover.contentViewController = NSHostingController(
                rootView: EventListView(calendarService: calendarService)
            )
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        statusItemManager?.stopUpdating()
        refreshTimer?.invalidate()
    }
}
