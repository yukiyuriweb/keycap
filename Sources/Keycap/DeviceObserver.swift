import AppKit
import Foundation
import IOKit

/// Watches for newly connected HID devices and system wake events without
/// requesting Input Monitoring or Accessibility permissions.
@MainActor
final class DeviceObserver {
    private let onTrigger: @MainActor () -> Void
    private var notificationPort: IONotificationPortRef?
    private var addedIterator: io_iterator_t = 0
    private var wakeObserver: NSObjectProtocol?
    private var debounceTask: Task<Void, Never>?

    init(onTrigger: @escaping @MainActor () -> Void) {
        self.onTrigger = onTrigger
    }

    func start() {
        stop()
        startWakeObserver()
        startHIDMatchingObserver()
    }

    func stop() {
        debounceTask?.cancel()
        debounceTask = nil

        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
            self.wakeObserver = nil
        }

        if addedIterator != 0 {
            IOObjectRelease(addedIterator)
            addedIterator = 0
        }

        if let notificationPort {
            IONotificationPortDestroy(notificationPort)
            self.notificationPort = nil
        }
    }

    private func startWakeObserver() {
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.scheduleTrigger()
            }
        }
    }

    private func startHIDMatchingObserver() {
        guard let matching = IOServiceMatching("IOHIDDevice") else { return }
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        notificationPort = port
        IONotificationPortSetDispatchQueue(port, DispatchQueue.main)

        let refcon = Unmanaged.passUnretained(self).toOpaque()

        let callback: IOServiceMatchingCallback = { refcon, iterator in
            var service = IOIteratorNext(iterator)
            var sawAny = false
            while service != 0 {
                sawAny = true
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }
            guard sawAny, let refcon else { return }
            let observer = Unmanaged<DeviceObserver>.fromOpaque(refcon).takeUnretainedValue()
            Task { @MainActor in
                observer.scheduleTrigger()
            }
        }

        let result = IOServiceAddMatchingNotification(
            port,
            kIOMatchedNotification,
            matching,
            callback,
            refcon,
            &addedIterator
        )

        guard result == KERN_SUCCESS else {
            IONotificationPortDestroy(port)
            notificationPort = nil
            return
        }

        // Drain initial devices so only newly attached devices trigger re-application.
        var service = IOIteratorNext(addedIterator)
        while service != 0 {
            IOObjectRelease(service)
            service = IOIteratorNext(addedIterator)
        }
    }

    private func scheduleTrigger() {
        debounceTask?.cancel()
        debounceTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            self?.onTrigger()
        }
    }
}
