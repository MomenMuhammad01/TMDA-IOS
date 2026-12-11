import Foundation
import Observation

@MainActor
@Observable
final class SessionModel {
    enum Phase {
        case starting
        case welcome
        case guest
        case restoring
        case account(AccountSession)
    }

    private(set) var phase: Phase = .starting
    private(set) var error: String?
    private(set) var credentialError: String?
    private(set) var guestError: String?
    private(set) var busy = false

    @ObservationIgnored private var guest: GuestSession?
    @ObservationIgnored private var guestRefreshRunning = false
    @ObservationIgnored private let authentication: any AuthRepository
    @ObservationIgnored private let accounts: any AccountRepository
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let guestPreference = "tmda.continuesAsGuest"

    init(authentication: any AuthRepository, accounts: any AccountRepository, defaults: UserDefaults = .standard) {
        self.authentication = authentication
        self.accounts = accounts
        self.defaults = defaults
    }

    var account: AccountSession? {
        if case .account(let value) = phase { return value }
        return nil
    }

    func restore() async {
        guard !busy else { return }
        busy = true
        error = nil
        defer { busy = false }

        do {
            guard let id = try authentication.storedSessionID() else {
                phase = defaults.bool(forKey: guestPreference) ? .guest : .welcome
                return
            }
            phase = .restoring
            let profile = try await accounts.profile(sessionID: id)
            try Task.checkCancellation()
            phase = .account(AccountSession(id: id, profile: profile))
        } catch is CancellationError {
            phase = .restoring
        } catch {
            if (error as? AppError)?.sessionInvalid == true {
                invalidateSession()
            } else {
                phase = .restoring
                self.error = error.tmdbMessageKey
            }
        }
    }

    enum Credential {
        case username, password
    }

    func validateCredentials(username: String, password: String) -> Credential? {
        let missing: Credential
        if username.nonBlank == nil {
            missing = .username
        } else if password.isEmpty {
            missing = .password
        } else {
            credentialError = nil
            return nil
        }
        credentialError = "Enter your TMDB username and password."
        return missing
    }

    func signIn(username: String, password: String) async {
        guard !busy, account == nil else { return }
        guard validateCredentials(username: username, password: password) == nil,
              let username = username.nonBlank else { return }

        busy = true
        error = nil
        defer { busy = false }

        do {
            let session = try await authentication.signIn(username: username, password: password)

            guest = nil
            guestError = nil
            defaults.set(false, forKey: guestPreference)
            phase = .account(session)
        } catch {
            if !(error is CancellationError) { self.error = error.tmdbMessageKey }
        }
    }

    func continueAsGuest() async {
        guard !busy, account == nil else { return }
        defaults.set(true, forKey: guestPreference)
        phase = .guest
        error = nil
        await refreshGuestIfNeeded()
    }

    func refreshGuestIfNeeded() async {
        guard case .guest = phase, !guestRefreshRunning, !busy,
              guest?.expiresAt ?? .distantPast <= .now else { return }
        guestRefreshRunning = true
        guest = nil
        guestError = nil
        defer { guestRefreshRunning = false }

        do {
            let value = try await authentication.createGuest()
            try Task.checkCancellation()
            guard case .guest = phase else { return }
            guest = value
        } catch is CancellationError {
            return
        } catch {
            guard case .guest = phase else { return }
            guestError = error.tmdbMessageKey
        }
    }

    func signOut(localOnly: Bool = false) async {
        guard !busy else { return }
        busy = true
        error = nil
        defer { busy = false }

        do {
            try await authentication.signOut(activeSessionID: account?.id, localOnly: localOnly)
            defaults.set(true, forKey: guestPreference)
            phase = .guest
        } catch is CancellationError {
            return
        } catch {
            self.error = error.tmdbMessageKey
        }
    }

    func refresh() async {
        switch phase {
        case .account: await refreshProfile()
        case .guest: await refreshGuestIfNeeded()
        case .restoring: await restore()
        case .starting, .welcome: break
        }
    }

    private func refreshProfile() async {
        guard let account, !busy else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            let profile = try await accounts.profile(sessionID: account.id)
            try Task.checkCancellation()
            phase = .account(AccountSession(id: account.id, profile: profile))
        } catch is CancellationError {
            return
        } catch {
            handleAccountError(error, sessionID: account.id)
            if self.error == nil { self.error = error.tmdbMessageKey }
        }
    }

    func clearError() {
        error = nil
        credentialError = nil
    }

    func handleAccountError(_ error: Error, sessionID: String) {
        guard account?.id == sessionID, (error as? AppError)?.sessionInvalid == true else { return }
        invalidateSession()
    }

    private func invalidateSession() {
        do {
            try authentication.clearStoredSession()
            defaults.set(true, forKey: guestPreference)
            phase = .guest
            error = AppError.rejected(http: 401, code: 17).messageKey
        } catch {
            phase = .restoring
            self.error = error.tmdbMessageKey
        }
    }
}
