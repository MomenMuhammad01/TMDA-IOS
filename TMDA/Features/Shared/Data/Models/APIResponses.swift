struct TMDBPage<Value: Decodable & Sendable>: Decodable, Sendable {
    let page: Int
    let results: [Value]
    let totalPages: Int

    func map<Item: Sendable>(_ transform: (Value) -> Item) -> Page<Item> {
        Page(items: results.map(transform), number: page, total: totalPages, maximumPage: 500)
    }
}

struct Results<Value: Decodable & Sendable>: Decodable, Sendable {
    let results: [Value]
}

struct TMDBMutation: Decodable, Sendable {
    let success: Bool?
    let statusCode: Int?
}
