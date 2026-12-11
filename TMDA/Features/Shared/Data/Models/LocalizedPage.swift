struct LocalizedPage<Item: Sendable & Hashable>: Hashable, Sendable {
    let page: Page<Item>
    let language: AppLanguage
}
