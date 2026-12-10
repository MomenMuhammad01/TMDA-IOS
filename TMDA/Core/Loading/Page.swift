import Foundation

struct Page<Item: Sendable>: Sendable {
    let items: [Item]
    let number: Int
    let total: Int

    var next: Int? { number >= 1 && number < min(total, 500) ? number + 1 : nil }
}

extension Page: Equatable where Item: Equatable {}
extension Page: Hashable where Item: Hashable {}

struct LocalizedPage<Item: Sendable & Hashable>: Hashable, Sendable {
    let page: Page<Item>
    let language: AppLanguage
}
