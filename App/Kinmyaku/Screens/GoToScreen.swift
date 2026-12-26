import SwiftUI

/// A long list of places to jump to, only in the versions for trying things out.
struct GoToScreen: View {
    struct Place: Equatable {
        let title: String
        let group: String
    }

    let places: [Place]
    /// Given the number of the place in `places`.
    let go: (Int) -> Void
    let close: () -> Void

    var body: some View {
        MenuFrame(title: "Test: go to", close: close) { size in
            Page {
                ForEach(groups, id: \.self) { group in
                    Text(group).font(.carved(18)).accessibilityAddTraits(.isHeader).padding(.top, 12).padding(.bottom, 7)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: max(1, Int(size.width / 190))), spacing: 8) {
                        ForEach(places.indices.filter { places[$0].group == group }, id: \.self) { index in
                            Button(places[index].title) { go(index) }
                                .buttonStyle(InkButtonStyle(kind: .blue, size: 15, height: 46, fills: true))
                        }
                    }
                }
            }
        }
    }

    /// In the order in which they first come up.
    private var groups: [String] {
        places.reduce(into: []) { if !$0.contains($1.group) { $0.append($1.group) } }
    }
}
