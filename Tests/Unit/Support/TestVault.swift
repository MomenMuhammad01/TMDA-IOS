@testable import TMDA

final class TestVault: SessionVault {
    private let rejectsWrites: Bool
    private var value: String?

    init(initialValue: String? = nil, rejectsWrites: Bool = false) {
        value = initialValue
        self.rejectsWrites = rejectsWrites
    }

    func read() -> String? { value }
    func store(_ sessionID: String) throws {
        if rejectsWrites { throw AppError.storage }
        value = sessionID
    }

    func remove() { value = nil }
}
