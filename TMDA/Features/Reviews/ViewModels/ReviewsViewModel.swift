extension LocalizedListModel where Item == Review {
    convenience init(id: MediaID, initial: LocalizedPage<Review>, repository: any ReviewRepository) {
        self.init(initial: initial) { language, page, refresh in
            try await repository.reviews(id, page: page, language: language, refresh: refresh)
        }
    }
}
