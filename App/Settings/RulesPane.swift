import SwiftUI
import LianaKit

struct RulesPane: View {
    @Environment(SettingsModel.self) private var settings
    @State private var editedRule: Rule?

    var body: some View {
        PaneHeader(title: "Rules", caption: "The first match wins. Drag to reorder.") {
            Button("Add Rule", systemImage: "plus", action: addRule).buttonStyle(.raised)
        }
        Group {
            if settings.configuration.rules.isEmpty {
                EmptyRules()
            } else {
                list
                Hairline()
                RuleTester()
            }
        }
        .sheet(item: $editedRule) { rule in
            let isSaved = settings.configuration.rules.contains { $0.id == rule.id }
            RuleEditor(rule: rule, onSave: save, onDelete: isSaved ? { delete(rule) } : nil)
        }
    }

    private var list: some View {
        @Bindable var settings = settings
        let rules = settings.configuration.rules
        return List {
            ForEach($settings.configuration.rules) { $rule in
                RuleRow(rule: $rule, onEdit: { editedRule = rule }, onDelete: { delete(rule) })
                    .cardRow(isFirst: rule.id == rules.first?.id, isLast: rule.id == rules.last?.id)
            }
            .onMove { settings.configuration.rules.move(fromOffsets: $0, toOffset: $1) }
        }
        .cardList()
    }

    private func addRule() {
        editedRule = Rule(patterns: [URLPattern("")])
    }

    private func save(_ rule: Rule) {
        if let index = settings.configuration.rules.firstIndex(where: { $0.id == rule.id }) {
            settings.configuration.rules[index] = rule
        } else {
            settings.configuration.rules.append(rule)
        }
    }

    private func delete(_ rule: Rule) {
        settings.configuration.rules.removeAll { $0.id == rule.id }
    }
}

private struct EmptyRules: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "arrow.triangle.branch")
                .font(.system(size: 16))
                .foregroundStyle(Color.inkMuted)
                .frame(width: 40, height: 40)
                .well(cornerRadius: 12)
                .padding(.bottom, 6)
            Text("No rules yet").font(.system(size: 13, weight: .medium))
            Caption("Send links to the right browser or profile based on the site, the app they came from, or the time of day.")
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct RuleRow: View {
    @Binding var rule: Rule
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(RuleText.links(rule)).font(rule.patterns.isEmpty ? .system(size: 13, weight: .medium) : .mono(12.5))
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let conditions = RuleText.conditions(rule) {
                    Text(conditions).font(.system(size: 11)).foregroundStyle(Color.inkMuted).lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "arrow.right").font(.system(size: 10, weight: .medium)).foregroundStyle(Color.inkFaint)
            DestinationLabel(action: rule.action)
                .frame(width: 170, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Opens in")
            Button("Edit", systemImage: "pencil", action: onEdit)
                .buttonStyle(.ghost)
                .help("Edit this rule")
        }
        .opacity(rule.isEnabled ? 1 : 0.5)
        .padding(.trailing, 44)
        .overlay(alignment: .trailing) {
            Switch("Enabled", isOn: $rule.isEnabled).help(rule.isEnabled ? "Turn this rule off" : "Turn this rule on")
        }
        .padding(.vertical, 8)
        .frame(minHeight: 52)
        .contentShape(.rect)
        .onTapGesture(count: 2, perform: onEdit)
        .contextMenu {
            Button("Edit…", action: onEdit)
            Button("Delete", role: .destructive, action: onDelete)
        }
    }
}

enum RuleText {
    static func links(_ rule: Rule) -> String {
        guard let first = rule.patterns.first else { return "Any link" }
        return rule.patterns.count == 1 ? first.text : "\(first.text) and \(rule.patterns.count - 1) more"
    }

    static func conditions(_ rule: Rule) -> String? {
        let apps = rule.sourceApps.isEmpty ? nil : "From " + rule.sourceApps.map(\.name).formatted(.list(type: .or))
        let parts = [apps, rule.schedule.map(ScheduleText.summary)].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: "  ·  ")
    }
}

/// Shows where a link would go without opening it.
private struct RuleTester: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(BrowserCatalog.self) private var catalog
    @State private var text = ""
    @State private var sourceApp: SourceApp?

    var body: some View {
        HStack(spacing: 8) {
            WellField(title: "Test a link", prompt: "Paste a link to test your rules", text: $text, font: .mono(12))
            MenuButton {
                Picker("From", selection: $sourceApp) {
                    Text("Any app").tag(SourceApp?.none)
                    ForEach(knownApps) { Text($0.name).tag(SourceApp?.some($0)) }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } label: {
                Text("From \(sourceApp?.name ?? "any app")")
            }
            if let result {
                Text(result)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: 220)
                    .fixedSize()
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 52)
    }

    private var knownApps: [SourceApp] {
        Set(settings.configuration.rules.flatMap(\.sourceApps))
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private var result: String? {
        guard !text.isEmpty else { return nil }
        let address = text.contains("://") ? text : "https://" + text
        guard let url = LinkParser.url(from: address) else { return "Not a valid link" }
        let engine = RoutingEngine(rules: settings.configuration.rules, fallback: settings.configuration.fallback)
        let decision = engine.decide(LinkRequest(url: url, sourceAppID: sourceApp?.id))
        let destination = DestinationTitle.text(for: decision.action, in: catalog)
        guard let index = settings.configuration.rules.firstIndex(where: { $0.id == decision.ruleID }) else {
            return "→ \(destination) (no rule)"
        }
        return "→ \(destination) (rule \(index + 1))"
    }
}
