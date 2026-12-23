import Foundation
import Testing
@testable import LianaKit

@Suite struct RoutingEngineTests {
    private let work = RouteAction.open(destination: Destination(browserID: "chrome", profileID: "Work"))
    private let home = RouteAction.open(destination: Destination(browserID: "safari"))
    private let slack = SourceApp(id: "com.tinyspeck.slackmacgap", name: "Slack")
    private let github = URL(string: "https://github.com/acme")!

    private func action(_ rules: [Rule], _ url: URL, from app: String? = nil) -> RouteAction {
        RoutingEngine(rules: rules, fallback: .ask).decide(LinkRequest(url: url, sourceAppID: app)).action
    }

    @Test func firstMatchWins() {
        let rules = [
            Rule(patterns: [URLPattern("github.com/acme")], action: work),
            Rule(patterns: [URLPattern("github.com")], action: home),
        ]
        #expect(action(rules, github) == work)
        #expect(action(rules.reversed(), github) == home)
    }

    @Test func disabledRulesAreSkipped() {
        #expect(action([Rule(isEnabled: false, action: work)], github) == .ask)
    }

    @Test func fallsBackWhenNothingMatches() {
        let engine = RoutingEngine(rules: [Rule(patterns: [URLPattern("a.com")], action: work)], fallback: home)
        #expect(engine.decide(LinkRequest(url: github)) == RouteDecision(action: home, ruleID: nil))
    }

    @Test func sourceAppMustMatch() {
        let rules = [Rule(sourceApps: [slack], action: work)]
        #expect(action(rules, github, from: "com.tinyspeck.SlackMacGap") == work)
        #expect(action(rules, github, from: "com.apple.mail") == .ask)
        #expect(action(rules, github, from: nil) == .ask)
    }

    @Test func everyConditionMustHold() {
        let rules = [Rule(patterns: [URLPattern("github.com")], sourceApps: [slack], action: work)]
        #expect(action(rules, github, from: slack.id) == work)
        #expect(action(rules, github, from: "other") == .ask)
        #expect(action(rules, URL(string: "https://a.com")!, from: slack.id) == .ask)
    }

    @Test func scheduleLimitsARule() {
        let never = Schedule(days: [], start: TimeOfDay(hour: 0), end: TimeOfDay(hour: 0))
        let always = Schedule(days: Set(Weekday.allCases), start: TimeOfDay(hour: 0), end: TimeOfDay(hour: 0))
        #expect(action([Rule(schedule: never, action: work)], github) == .ask)
        #expect(action([Rule(schedule: always, action: work)], github) == work)
    }

    @Test func invalidPatternsNeverTurnIntoMatchAll() {
        #expect(action([Rule(patterns: [URLPattern("(", syntax: .regex)], action: work)], github) == .ask)
    }

    @Test func aThousandRulesDecideInstantly() {
        let rules = (0..<1000).map { Rule(patterns: [URLPattern("site\($0).com/path")], action: work) }
        let engine = RoutingEngine(rules: rules, fallback: .ask)
        let elapsed = ContinuousClock().measure { _ = engine.decide(LinkRequest(url: github)) }
        #expect(elapsed < .milliseconds(50))
    }
}
