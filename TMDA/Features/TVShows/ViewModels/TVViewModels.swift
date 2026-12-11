extension BrowseModel where Shelf == TVShelf {
    convenience init(repository: any TVRepository) {
        self.init(shelves: TVShelf.allCases) { shelf, language, refresh in
            try await repository.shelf(shelf, page: 1, language: language, refresh: refresh)
        }
    }
}

extension LocalizedListModel where Item == CatalogItem {
    convenience init(
        source: CatalogSource<TVShelf>, initial: LocalizedPage<CatalogItem>, repository: any TVRepository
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

extension DetailModel where Value == TVDetails {
    convenience init(id: Int, repository: any TVRepository) {
        self.init { try await repository.details(id, language: $0) }
    }
}

extension DetailModel where Value == Season {
    convenience init(series: Int, number: Int, repository: any TVRepository) {
        self.init { try await repository.season(seriesID: series, number: number, language: $0) }
    }
}

extension DetailModel where Value == Episode {
    convenience init(series: Int, season: Int, number: Int, repository: any TVRepository) {
        self.init {
            try await repository.episode(seriesID: series, season: season, number: number, language: $0)
        }
    }
}
