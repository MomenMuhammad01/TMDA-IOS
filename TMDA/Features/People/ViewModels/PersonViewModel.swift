extension DetailModel where Value == PersonDetails {
    convenience init(id: Int, repository: any PeopleRepository) {
        self.init { try await repository.person(id, language: $0) }
    }
}
