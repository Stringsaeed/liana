import CoreGraphics

/// Fixed sizes, so the panel's frame is known before anything is laid out.
@MainActor
enum PickerMetrics {
    static let width: CGFloat = 372
    static let headerHeight: CGFloat = 60
    static let noticeHeight: CGFloat = 34
    static let titleHeight: CGFloat = 28
    static let rowHeight: CGFloat = 44
    static let listPadding: CGFloat = 6
    static let footerHeight: CGFloat = 40
    static let cornerRadius: CGFloat = 18
    /// Follows the panel's corner.
    static let rowCornerRadius = cornerRadius - listPadding
    static let maxVisibleRows = 9

    /// The pointer rests on the header, so a double-clicked link can't choose a browser by accident.
    static let pointerAnchor = CGPoint(x: 60, y: headerHeight / 2)

    static func listHeight(rows: Int) -> CGFloat {
        CGFloat(min(max(rows, 1), maxVisibleRows)) * rowHeight
    }

    static func size(for model: PickerModel) -> CGSize {
        let notice = model.notice == nil ? 0 : noticeHeight
        let list = titleHeight + listHeight(rows: model.entries.count) + listPadding
        return CGSize(width: width, height: headerHeight + notice + list + footerHeight)
    }
}
