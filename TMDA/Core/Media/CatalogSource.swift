enum CatalogSource<Shelf: Hashable>: Hashable {
    case shelf(Shelf)
    case related(Int, RelatedKind)
}
