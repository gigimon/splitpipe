import AppKit
import Dispatch
import SwiftUI

/// Reports whether the specific window containing this view is on screen.
struct WindowVisibility: NSViewRepresentable {
    let onChange: (Bool) -> Void

    func makeNSView(context: Context) -> ObserverView {
        let view = ObserverView()
        view.onChange = onChange
        return view
    }

    func updateNSView(_ view: ObserverView, context: Context) {
        view.onChange = onChange
        view.update()
    }

    final class ObserverView: NSView {
        var onChange: ((Bool) -> Void)?
        private weak var observedWindow: NSWindow?
        private var occlusionObserver: NSObjectProtocol?
        private var currentValue: Bool?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if observedWindow !== window { observe(window) }
            update()
        }

        deinit {
            if let occlusionObserver { NotificationCenter.default.removeObserver(occlusionObserver) }
        }

        func update() {
            let visible = window.map { !$0.isMiniaturized && $0.occlusionState.contains(.visible) } ?? false
            guard currentValue != visible else { return }
            currentValue = visible
            DispatchQueue.main.async { [weak self] in
                guard let self, self.currentValue == visible else { return }
                self.onChange?(visible)
            }
        }

        private func observe(_ window: NSWindow?) {
            if let occlusionObserver { NotificationCenter.default.removeObserver(occlusionObserver) }
            observedWindow = window
            guard let window else { return }
            occlusionObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main
            ) { [weak self, weak window] _ in
                guard let self, let window, self.observedWindow === window else { return }
                self.update()
            }
        }
    }
}
