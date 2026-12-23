import SwiftUI
import LianaKit
import UniformTypeIdentifiers

struct RuleEditor: View {
    let onSave: (Rule) -> Void
    /// `nil` for a rule that hasn't been added yet.
    let onDelete: (() -> Void)?
    @State private var rule: Rule
    @Environment(\.dismiss) private var dismiss

    init(rule: Rule, onSave: @escaping (Rule) -> Void, onDelete: (() -> Void)?) {
        self.onSave = onSave
        self.onDelete = onDelete
        _rule = State(initialValue: rule)
    }

    var body: some View {
        SheetLayout(title: onDelete == nil ? "New Rule" : "Edit Rule") {
            SettingsGroup(title: "Destination") {
                SettingsRow(
                    title: "Open in",
                    caption: savedRule.matchesEverything
                        ? "This matches every link, so rules below it won’t run."
                        : nil
                ) {
                    DestinationPicker(title: "Open in", selection: $rule.action)
                }
            }
            PatternsSection(patterns: $rule.patterns)
            SourceAppsSection(apps: $rule.sourceApps)
            ScheduleSection(schedule: $rule.schedule)
        } buttons: {
            if let onDelete {
                Button("Delete Rule", role: .destructive) {
                    onDelete()
                    dismiss()
                }
                .buttonStyle(.raised(.destructive))
            }
            Spacer()
            Button("Cancel", role: .cancel) { dismiss() }
                .buttonStyle(.raised)
                .keyboardShortcut(.cancelAction)
            Button(onDelete == nil ? "Add Rule" : "Save") {
                onSave(savedRule)
                dismiss()
            }
            .buttonStyle(.raised(.primary))
            .keyboardShortcut(.defaultAction)
            .disabled(!isValid)
        }
        .frame(width: 540, height: 600)
    }

    /// Fields left blank aren't conditions.
    private var savedRule: Rule {
        var rule = rule
        rule.patterns = rule.patterns.compactMap { pattern in
            let text = pattern.text.trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? nil : URLPattern(text, syntax: pattern.syntax)
        }
        return rule
    }

    private var isValid: Bool {
        savedRule.patterns.allSatisfy { $0.problem == nil } && rule.schedule?.days.isEmpty != true
    }
}

private struct PatternsSection: View {
    @Binding var patterns: [URLPattern]
    @FocusState private var focusedLink: Int?

    var body: some View {
        SettingsGroup(
            title: "Links",
            caption: patterns.isEmpty
                ? "Any link."
                : "github.com also covers its subdomains. Add a path to be more specific, or use * as a wildcard."
        ) {
            ForEach(patterns.indices, id: \.self) { index in
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        WellField(
                            title: "Link",
                            prompt: prompt(for: patterns[index]),
                            text: $patterns[index].text,
                            font: .mono(12)
                        )
                        .focused($focusedLink, equals: index)
                        Segmented(title: "Match by", selection: $patterns[index].syntax, options: [
                            (.address, "Address"), (.regex, "Regex"),
                        ])
                        RemoveButton { patterns.remove(at: index) }
                    }
                    if let problem = patterns[index].problem, problem != .empty {
                        Text(problem.message).font(.system(size: 11.5)).foregroundStyle(Color.danger)
                    }
                }
                .padding(.top, 12)
            }
            Button("Add Link", systemImage: "plus") { patterns.append(URLPattern("")) }
                .buttonStyle(.raised)
                .padding(.vertical, 12)
        }
        .onAppear { focusedLink = patterns.indices.first }
    }

    private func prompt(for pattern: URLPattern) -> String {
        pattern.syntax == .regex ? #"^https://.*\.example\.com/"# : "github.com/acme"
    }
}

private struct SourceAppsSection: View {
    @Binding var apps: [SourceApp]
    @State private var isChoosingFile = false

    var body: some View {
        SettingsGroup(title: "Opened from", caption: apps.isEmpty ? "Any app." : nil) {
            ForEach(apps) { app in
                HStack(spacing: 9) {
                    Image(nsImage: icon(for: app)).resizable().frame(width: 20, height: 20)
                    Text(app.name).font(.system(size: 13))
                    Spacer()
                    RemoveButton { apps.removeAll { $0.id == app.id } }
                }
                .frame(height: 40)
                Hairline()
            }
            MenuButton {
                ForEach(runningApps) { app in
                    Button(app.name) { add(app) }
                }
                Divider()
                Button("Choose Another App…") { isChoosingFile = true }
            } label: {
                Text("Add App")
            }
            .padding(.vertical, 12)
        }
        .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [.application]) { result in
            guard let url = try? result.get(), let id = Bundle(url: url)?.bundleIdentifier else { return }
            add(SourceApp(id: id, name: AppName.name(at: url)))
        }
        .fileDialogDefaultDirectory(URL(filePath: "/Applications"))
    }

    private var runningApps: [SourceApp] {
        let running = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app in app.bundleIdentifier.map { SourceApp(id: $0, name: app.localizedName ?? $0) } }
        return Set(running).subtracting(apps)
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private func add(_ app: SourceApp) {
        guard !apps.contains(where: { $0.id == app.id }) else { return }
        apps.append(app)
    }

    private func icon(for app: SourceApp) -> NSImage {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.id) else {
            return NSWorkspace.shared.icon(for: .application)
        }
        return NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false))
    }
}

private struct ScheduleSection: View {
    @Binding var schedule: Schedule?

    var body: some View {
        SettingsGroup(title: "Schedule") {
            SettingsRow(title: "Only at certain times") {
                Switch("Only at certain times", isOn: Binding(
                    get: { schedule != nil },
                    set: { schedule = $0 ? .workHours : nil }
                ))
            }
            if let current = schedule {
                Hairline()
                SettingsRow(title: "Days") {
                    HStack(spacing: 3) {
                        ForEach(Weekday.ordered(for: .current), id: \.self) { day in
                            Toggle(ScheduleText.shortName(day), isOn: contains(day)).toggleStyle(DayToggleStyle())
                        }
                    }
                }
                Hairline()
                SettingsRow(title: "Hours", caption: note(for: current)) {
                    HStack {
                        DatePicker("From", selection: time(\.start), displayedComponents: .hourAndMinute)
                        Text("to").font(.system(size: 12)).foregroundStyle(Color.inkMuted)
                        DatePicker("To", selection: time(\.end), displayedComponents: .hourAndMinute)
                    }
                    .labelsHidden()
                }
            }
        }
    }

    private func note(for schedule: Schedule) -> String? {
        if schedule.days.isEmpty { return "Choose at least one day." }
        if schedule.isAllDay { return "Applies all day." }
        if schedule.isOvernight { return "Runs past midnight and ends the next morning." }
        return nil
    }

    private func contains(_ day: Weekday) -> Binding<Bool> {
        Binding(
            get: { schedule?.days.contains(day) ?? false },
            set: { isOn in
                if isOn { schedule?.days.insert(day) } else { schedule?.days.remove(day) }
            }
        )
    }

    private func time(_ keyPath: WritableKeyPath<Schedule, TimeOfDay>) -> Binding<Date> {
        Binding(
            get: { ScheduleText.date(schedule?[keyPath: keyPath] ?? TimeOfDay(hour: 0)) },
            set: { schedule?[keyPath: keyPath] = ScheduleText.timeOfDay($0) }
        )
    }
}

private struct DayToggleStyle: ToggleStyle {
    func makeBody(configuration: ToggleStyleConfiguration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            configuration.label
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(configuration.isOn ? Color.irisInk : .inkMuted)
                .frame(minWidth: 38, minHeight: 24)
                .background(configuration.isOn ? Color.irisSoft : .ink.opacity(0.05), in: .rect(cornerRadius: 6, style: .continuous))
                .contentShape(.rect)
                .focusShape(cornerRadius: 6)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}
