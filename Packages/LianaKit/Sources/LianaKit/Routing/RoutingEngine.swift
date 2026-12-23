import Foundation

public struct LinkRequest: Sendable {
    public var url: URL
    public var sourceAppID: String?
    public var date: Date

    public init(url: URL, sourceAppID: String? = nil, date: Date = .now) {
        self.url = url
        self.sourceAppID = sourceAppID
        self.date = date
    }
}

public struct RouteDecision: Hashable, Sendable {
    public var action: RouteAction
    /// The rule that decided, or `nil` when the fallback applied.
    public var ruleID: Rule.ID?
}

/// Decides where a link goes. The first enabled rule that matches wins.
public struct RoutingEngine: Sendable {
    private struct CompiledRule: Sendable {
        let id: Rule.ID
        /// `nil` means any link. An empty array means every pattern was invalid, so nothing matches.
        let matchers: [URLMatcher]?
        let sourceAppIDs: Set<String>
        let schedule: Schedule?
        let action: RouteAction

        init(_ rule: Rule) {
            id = rule.id
            matchers = rule.patterns.isEmpty ? nil : rule.patterns.compactMap { try? URLMatcher($0) }
            sourceAppIDs = Set(rule.sourceApps.map { $0.id.lowercased() })
            schedule = rule.schedule
            action = rule.action
        }

        func matches(_ request: LinkRequest, calendar: Calendar) -> Bool {
            if !sourceAppIDs.isEmpty {
                guard let source = request.sourceAppID?.lowercased(), sourceAppIDs.contains(source) else {
                    return false
                }
            }
            if let schedule, !schedule.contains(request.date, calendar: calendar) { return false }
            guard let matchers else { return true }
            return matchers.contains { $0.matches(request.url) }
        }
    }

    private let rules: [CompiledRule]
    private let fallback: RouteAction

    public init(rules: [Rule], fallback: RouteAction) {
        self.rules = rules.filter(\.isEnabled).map(CompiledRule.init)
        self.fallback = fallback
    }

    public func decide(_ request: LinkRequest, calendar: Calendar = .current) -> RouteDecision {
        if let rule = rules.first(where: { $0.matches(request, calendar: calendar) }) {
            return RouteDecision(action: rule.action, ruleID: rule.id)
        }
        return RouteDecision(action: fallback, ruleID: nil)
    }
}
