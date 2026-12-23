// Draws the app icon's artwork from the app's own logo. Run it with Scripts/make-artwork.sh.
// The rest of the icon, including what keeps macOS from adding depth to it, is in AppIcon.icon/icon.json.
import SwiftUI

@main
private enum MakeIcon {
    static let canvas: CGFloat = 1024
    static let logoHeight: CGFloat = 620

    static func main() throws {
        let scale = logoHeight / LogoMark.size.height
        let x = (canvas - LogoMark.size.width * scale) / 2
        let y = (canvas - logoHeight) / 2
        let svg = """
        <svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
          <g transform="translate(\(x) \(y)) scale(\(scale))" fill="none" stroke-width="\(LogoMark.lineWidth)" stroke-linecap="round">
            <path stroke="#A6B9F5" d="\(data(LogoMark.poles))"/>
            <path stroke="#1447E6" d="\(data(LogoMark.vine))"/>
          </g>
        </svg>

        """
        try svg.write(to: URL(filePath: CommandLine.arguments[1]), atomically: true, encoding: .utf8)
    }

    private static func data(_ path: Path) -> String {
        var data: [String] = []
        path.forEach { element in
            switch element {
            case .move(let to): data.append("M\(to.x) \(to.y)")
            case .line(let to): data.append("L\(to.x) \(to.y)")
            case .curve(let to, let c1, let c2): data.append("C\(c1.x) \(c1.y) \(c2.x) \(c2.y) \(to.x) \(to.y)")
            case .quadCurve(let to, let c): data.append("Q\(c.x) \(c.y) \(to.x) \(to.y)")
            case .closeSubpath: data.append("Z")
            }
        }
        return data.joined()
    }
}
