extension BrowseModel where Shelf == MovieShelf {
    convenience init(repository: any MovieRepository) {
        self.init(shelves: MovieShelf.allCases) { shelf, language, refresh in
            try await repository.shelf(shelf, page: 1, language: language, refresh: refresh)
        }
    }
}

extension LocalizedListModel where Item == CatalogItem {
    convenience init(
        source: CatalogSource<MovieShelf>, initial: LocalizedPage<CatalogItem>, repository: any MovieRepository
    ) {
        self.init(initial: initial) { language, page, refresh in
            switch source {
            case .shelf(let shelf):
                try await repository.shelf(shelf, page: page, language: language, refresh: refresh)
            case .related(let id, let kind):
                try await repository.related(kind, to: id, page: page, language: language, refresh: refresh)
            }
        }
    }
}

extension DetailModel where Value == MovieDetails {
    convenience init(id: Int, repository: any MovieRepository) {
        self.init { try await repository.details(id, language: $0) }
    }
}
