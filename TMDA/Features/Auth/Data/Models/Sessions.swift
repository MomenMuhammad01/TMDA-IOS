import Foundation

struct AccountSession: Sendable {
    let id: String
    let profile: AccountProfile
}

struct GuestSession: Sendable {
    let id: String
    let expiresAt: Date
}
