import Foundation

/// Reads the profile list Chromium keeps in its `Local State` file.
enum ChromiumProfiles {
    private struct LocalState: Decodable {
        struct ProfileSection: Decodable {
            let infoCache: [String: Info]
            let profilesOrder: [String]?

            enum CodingKeys: String, CodingKey {
                case infoCache = "info_cache"
                case profilesOrder = "profiles_order"
            }
        }

        struct Info: Decodable {
            let name: String?
            // Signed 32-bit ARGB. The seed is the vivid color the user picked; zero means none.
            let colorSeed: Int64?
            let highlightColor: Int64?

            var color: UInt32? {
                let argb = colorSeed.flatMap { $0 == 0 ? nil : $0 } ?? highlightColor
                return argb.map { UInt32(truncatingIfNeeded: $0) & 0xFFFFFF }
            }

            enum CodingKeys: String, CodingKey {
                case name
                case colorSeed = "profile_color_seed"
                case highlightColor = "profile_highlight_color"
            }
        }

        /// Absent until the browser has finished its first launch.
        let profile: ProfileSection?
    }

    private static let internalProfiles: Set<String> = ["Guest Profile", "System Profile"]

    static func parse(_ data: Data) throws -> [BrowserProfile] {
        guard let section = try JSONDecoder().decode(LocalState.self, from: data).profile else { return [] }
        let order = section.profilesOrder ?? []

        let directories = section.infoCache.keys
            .filter { !internalProfiles.contains($0) }
            .sorted { lhs, rhs in
                let left = order.firstIndex(of: lhs) ?? .max
                let right = order.firstIndex(of: rhs) ?? .max
                if left != right { return left < right }
                if (lhs == "Default") != (rhs == "Default") { return lhs == "Default" }
                return lhs.localizedStandardCompare(rhs) == .orderedAscending
            }

        let names = directories.map { directory in
            section.infoCache[directory]?.name.flatMap { $0.isEmpty ? nil : $0 } ?? directory
        }
        return zip(directories, names).map { directory, name in
            let isDuplicate = names.count { $0 == name } > 1
            return BrowserProfile(
                id: directory,
                name: isDuplicate ? "\(name) (\(directory))" : name,
                color: section.infoCache[directory]?.color
            )
        }
    }
}
