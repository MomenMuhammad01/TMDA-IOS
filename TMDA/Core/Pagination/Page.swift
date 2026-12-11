struct Page<Item: Sendable>: Sendable {
    let items: [Item]
    let number: Int
    let total: Int
    private let lastPage: Int

    init(items: [Item], number: Int, total: Int, maximumPage: Int? = nil) {
        self.items = items
        self.number = number
        self.total = total
        self.lastPage = min(total, maximumPage ?? total)
    }

    var next: Int? { number >= 1 && number < lastPage ? number + 1 : nil }
}

extension Page: Equatable where Item: Equatable {}
extension Page: Hashable where Item: Hashable {}
