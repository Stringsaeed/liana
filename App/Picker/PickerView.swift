import SwiftUI
import LianaKit

struct PickerView: View {
    let model: PickerModel
    let icon: (Browser) -> NSImage
    let sourceIcon: (SourceApp) -> NSImage?
    let onHover: (Int) -> Void
    let onChoose: (Int) -> Void
    let onCopy: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if let link = model.link {
                PickerHeader(
                    link: link,
                    sourceIcon: link.source.flatMap(sourceIcon),
                    waitingCount: model.waitingCount,
                    onCopy: onCopy
                )
                .overlay(alignment: .bottom) { Hairline() }
            }
            if let notice = model.notice { PickerNotice(text: notice) }
            PickerTitle(mode: model.mode, host: model.link?.url.routingHost)
            list.padding(.bottom, PickerMetrics.listPadding)
            PickerFooter(mode: model.mode, canAlwaysOpen: model.canAlwaysOpen)
                .overlay(alignment: .top) { Hairline() }
        }
        .foregroundStyle(Color.ink)
        .frame(width: PickerMetrics.width)
        .floatingPanel(cornerRadius: PickerMetrics.cornerRadius)
        .ignoresSafeArea()
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(model.entries.enumerated()), id: \.element.id) { index, entry in
                        PickerRow(
                            entry: entry,
                            icon: icon(entry.browser),
                            keyHint: entry.shortcut?.uppercased() ?? (index < 9 ? "\(index + 1)" : nil),
                            isSelected: index == model.selection
                        )
                        .onContinuousHover { if case .active = $0 { onHover(index) } }
                        .onTapGesture { onChoose(index) }
                        .accessibilityAction { onChoose(index) }
                    }
                }
                .background(alignment: .top) {
                    PickerSelection().offset(y: CGFloat(model.selection) * PickerMetrics.rowHeight)
                }
                .padding(.horizontal, PickerMetrics.listPadding)
            }
            .scrollIndicators(model.entries.count > PickerMetrics.maxVisibleRows ? .automatic : .never)
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: PickerMetrics.listHeight(rows: model.entries.count))
            .onChange(of: model.selection) { _, selection in
                guard model.entries.indices.contains(selection) else { return }
                proxy.scrollTo(model.entries[selection].id)
            }
        }
    }
}

private struct PickerHeader: View {
    let link: IncomingLink
    let sourceIcon: NSImage?
    let waitingCount: Int
    let onCopy: () -> Void

    var body: some View {
        let text = LinkText(link.url)
        HStack(spacing: 11) {
            Group {
                if let sourceIcon {
                    Image(nsImage: sourceIcon).resizable()
                } else {
                    Image(systemName: "link").font(.system(size: 14, weight: .medium)).foregroundStyle(Color.inkMuted)
                }
            }
            .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                // Truncating the start keeps the registered domain, the part that shows where a link goes.
                Text(text.host)
                    .font(.system(size: 15, weight: .medium))
                    .truncationMode(.head)
                if !text.detail.isEmpty {
                    Text(text.detail)
                        .font(.mono(11))
                        .foregroundStyle(Color.inkMuted)
                        .truncationMode(.middle)
                }
            }
            // No tooltip here: the pointer rests on the header, so it would cover every picker.
            .lineLimit(1)

            Spacer(minLength: 0)

            if waitingCount > 0 {
                Text("+\(waitingCount)")
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .foregroundStyle(Color.irisInk)
                    .padding(.horizontal, 6)
                    .frame(height: 20)
                    .background(Color.irisSoft, in: .rect(cornerRadius: 5, style: .continuous))
                    .help("\(waitingCount) more to open")
            }
            Button("Copy Link", systemImage: "doc.on.doc", action: onCopy)
                .buttonStyle(.ghost)
                .focusable(false)
                .help("Copy link (⌘C)")
        }
        .padding(.leading, 15)
        .padding(.trailing, 12)
        .frame(height: PickerMetrics.headerHeight)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(link.source.map { "Link from \($0.name)" } ?? "Link")
    }
}

private struct PickerNotice: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.system(size: 11.5, weight: .medium))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .foregroundStyle(Color.warning)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: PickerMetrics.noticeHeight)
            .background(Color.warning.opacity(0.1))
    }
}

/// Says what a choice will do, which depends on the modifier key being held.
private struct PickerTitle: View {
    let mode: PickerMode
    let host: String?

    var body: some View {
        Text(title)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(mode == .open ? Color.inkFaint : .irisInk)
            .lineLimit(1)
            .truncationMode(.middle)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: PickerMetrics.titleHeight)
    }

    private var title: String {
        switch mode {
        case .open: "Open in"
        case .always: "Always open \(host ?? "") in"
        case .background: "Open in the background in"
        }
    }
}

private struct PickerSelection: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: PickerMetrics.rowCornerRadius, style: .continuous)
        shape
            .fill(Color.ink.opacity(0.08))
            .overlay { shape.strokeBorder(Color.ink.opacity(0.05)) }
            .frame(height: PickerMetrics.rowHeight)
    }
}

private struct PickerRow: View {
    let entry: PickerEntry
    let icon: NSImage
    let keyHint: String?
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 11) {
            Image(nsImage: icon)
                .resizable()
                .frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.profile?.name ?? entry.browser.name)
                    .font(.system(size: 13.5, weight: .medium))
                if let profile = entry.profile { ProfileCaption(profile: profile, browser: entry.browser) }
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            if let keyHint { KeyCap(keyHint) }
        }
        .padding(.leading, 9)
        .padding(.trailing, 11)
        .frame(height: PickerMetrics.rowHeight)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([entry.profile?.name, entry.browser.name].compactMap(\.self).joined(separator: ", "))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// The browser a profile belongs to, with the color the browser gives it.
struct ProfileCaption: View {
    let profile: BrowserProfile
    let browser: Browser

    var body: some View {
        HStack(spacing: 5) {
            if let color = profile.color {
                Circle()
                    .fill(Color(rgb: color))
                    .strokeBorder(Color.ink.opacity(0.25), lineWidth: 0.5)
                    .frame(width: 7, height: 7)
            }
            Text(browser.name)
        }
        .font(.system(size: 11))
        .foregroundStyle(Color.inkMuted)
    }
}

/// The keys that work here. A modifier lights up while it's held.
private struct PickerFooter: View {
    let mode: PickerMode
    let canAlwaysOpen: Bool

    var body: some View {
        HStack(spacing: 14) {
            hint("↩", "Open", isLit: true)
            if canAlwaysOpen { hint("⌘", "Always", isLit: mode == .always) }
            hint("⌥", "In background", isLit: mode == .background)
            Spacer(minLength: 0)
            KeyCap("esc")
        }
        .font(.system(size: 11.5))
        .foregroundStyle(Color.inkMuted)
        .lineLimit(1)
        .padding(.horizontal, 15)
        .frame(height: PickerMetrics.footerHeight)
    }

    private func hint(_ key: String, _ action: String, isLit: Bool) -> some View {
        HStack(spacing: 6) {
            KeyCap(key, isLit: isLit)
            Text(action)
        }
    }
}
