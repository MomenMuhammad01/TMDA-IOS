enum CatalogSource<Shelf: Hashable>: Hashable {
    case shelf(Shelf)
    case related(Int, RelatedKind)
}

enum RelatedKind: String, Sendable {
    case recommendations
    case similar

    var titleKey: String { self == .recommendations ? "Recommended" : "Similar Titles" }
}
