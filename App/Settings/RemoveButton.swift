import SwiftUI

struct RemoveButton: View {
    let action: () -> Void

    var body: some View {
        Button("Remove", systemImage: "xmark", action: action)
            .buttonStyle(.ghost)
            .help("Remove")
    }
}
