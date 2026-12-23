/// Case-insensitive matcher where `*` stands for any run of characters.
///
/// Uses greedy matching with a single backtrack point, so it cannot blow up the way a regular
/// expression built from the same pattern could.
struct Wildcard: Hashable, Sendable {
    private let pattern: [Character]

    init(_ pattern: String) {
        self.pattern = Array(pattern.lowercased())
    }

    func matches(_ text: String) -> Bool {
        let text = Array(text.lowercased())
        var textIndex = 0
        var patternIndex = 0
        var lastStar: Int?
        var resumeIndex = 0

        while textIndex < text.count {
            if patternIndex < pattern.count, pattern[patternIndex] == "*" {
                lastStar = patternIndex
                resumeIndex = textIndex
                patternIndex += 1
            } else if patternIndex < pattern.count, pattern[patternIndex] == text[textIndex] {
                patternIndex += 1
                textIndex += 1
            } else if let star = lastStar {
                patternIndex = star + 1
                resumeIndex += 1
                textIndex = resumeIndex
            } else {
                return false
            }
        }
        return pattern[patternIndex...].allSatisfy { $0 == "*" }
    }
}
