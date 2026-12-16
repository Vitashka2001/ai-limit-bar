import AppKit

/// Looks like a standard menu item, but a click does not close the menu,
/// so the refreshed values are visible right away.
final class RefreshMenuItemView: NSView {
    static let height: CGFloat = 24

    var title: String { didSet { needsDisplay = true; setAccessibilityLabel(title) } }
    var isEnabled = true { didSet { needsDisplay = true; setAccessibilityEnabled(isEnabled) } }
    private let shortcut: String
    private let icon: NSImage?
    private let onClick: () -> Void

    init(title: String, symbol: String, shortcut: String, onClick: @escaping () -> Void) {
        self.title = title
        self.shortcut = shortcut
        self.onClick = onClick
        icon = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        super.init(frame: NSRect(x: 0, y: 0, width: 420, height: Self.height))
        autoresizingMask = [.width]
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(title)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseUp(with event: NSEvent) {
        guard isEnabled, bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        onClick()
    }

    override func accessibilityPerformPress() -> Bool {
        guard isEnabled else { return false }
        onClick()
        return true
    }

    override func draw(_ dirtyRect: NSRect) {
        let highlighted = isEnabled && enclosingMenuItem?.isHighlighted == true
        if highlighted {
            NSColor.selectedContentBackgroundColor.setFill()
            NSBezierPath(roundedRect: bounds.insetBy(dx: 5, dy: 0), xRadius: 6, yRadius: 6).fill()
        }
        let textColor: NSColor = highlighted
            ? .selectedMenuItemTextColor
            : isEnabled ? .labelColor : .disabledControlTextColor
        let font = NSFont.menuFont(ofSize: 0)

        let configuration = NSImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [textColor]))
        if let image = icon?.withSymbolConfiguration(configuration) {
            image.draw(in: NSRect(
                x: 37.5 - image.size.width / 2,
                y: (bounds.height - image.size.height) / 2,
                width: image.size.width,
                height: image.size.height
            ))
        }

        let titleText = NSAttributedString(string: title, attributes: [.font: font, .foregroundColor: textColor])
        let textY = (bounds.height - titleText.size().height) / 2
        titleText.draw(at: NSPoint(x: 53, y: textY))
        let shortcutText = NSAttributedString(string: shortcut, attributes: [
            .font: font,
            .foregroundColor: highlighted ? textColor : NSColor.tertiaryLabelColor,
        ])
        shortcutText.draw(at: NSPoint(x: bounds.width - 18 - shortcutText.size().width, y: textY))
    }
}
