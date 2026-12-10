import SwiftUI

struct AccessScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @Environment(\.scenePhase) private var scenePhase
    @FocusState private var focus: Field?
    @State private var username = ""
    @State private var password = ""
    @State private var validation: String?
    let isWelcome: Bool
    let dismiss: () -> Void

    private enum Field { case username, password }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                heading
                fields
                if let error = validation ?? services.session.error {
                    Label(language.text(error), systemImage: "exclamationmark.circle")
                        .font(.subheadline)
                        .foregroundStyle(Theater.secondaryAccent)
                        .accessibilityIdentifier("sign-in-error")
                }
                accessButtons
            }
            .frame(maxWidth: 460)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
        }
        .scrollIndicators(.hidden)
        .contentMargins(.horizontal, Theater.gutter, for: .scrollContent)
        .scrollDismissesKeyboard(.interactively)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isWelcome {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: continueAsGuest) {
                        HStack(spacing: 6) {
                            Image(systemName: "person.crop.circle")
                                .accessibilityHidden(true)
                            Text(verbatim: language.text("Continue as Guest"))
                                .font(.subheadline.weight(.semibold))
                        }
                        .fixedSize()
                    }
                    .disabled(services.session.busy)
                    .accessibilityLabel(language.text("Continue as Guest"))
                    .accessibilityIdentifier("continue-as-guest")
                }
            } else {
                ToolbarItem(placement: .cancellationAction) {
                    Button(language.text("Cancel"), action: dismiss)
                        .disabled(services.session.busy)
                }
            }
        }
        .interactiveDismissDisabled(services.session.busy)
        .theaterScreen()
        .onAppear { services.session.clearError() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { password = "" }
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: language.text("Sign In"))
                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("sign-in-heading")
            Text(verbatim: language.text("Use your TMDB account to sync your watchlists."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 13) {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: language.text("Username")).font(.subheadline.weight(.semibold))
                    .accessibilityHidden(true)
                TextField(language.text("Username"), text: $username, prompt: Text(verbatim: ""))
                    .accessibilityLabel(language.text("Username"))
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .focused($focus, equals: .username)
                    .onSubmit { focus = .password }
                    .accessibilityIdentifier("username")
                    .modifier(AccessFieldStyle(isFocused: focus == .username))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: language.text("Password")).font(.subheadline.weight(.semibold))
                    .accessibilityHidden(true)
                SecureField(language.text("Password"), text: $password, prompt: Text(verbatim: ""))
                    .accessibilityLabel(language.text("Password"))
                    .textContentType(.password)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .focused($focus, equals: .password)
                    .onSubmit(submit)
                    .privacySensitive()
                    .accessibilityIdentifier("password")
                    .modifier(AccessFieldStyle(isFocused: focus == .password))

                HStack {
                    Spacer(minLength: 0)
                    BrowserLink(destination: URL(string: "https://www.themoviedb.org/reset-password")!) {
                        Text(verbatim: language.text("Forgot Password?"))
                            .font(.subheadline.weight(.medium))
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityHint(language.text("Opens the TMDB website"))
                    .accessibilityIdentifier("forgot-password")
                }
            }
        }
        .disabled(services.session.busy)
        .onChange(of: username) { _, _ in clearErrors() }
        .onChange(of: password) { _, _ in
            if !password.isEmpty { clearErrors() }
        }
    }

    private var accessButtons: some View {
        VStack(spacing: 11) {
            Button(action: submit) {
                Group {
                    if services.session.busy {
                        ProgressView().accessibilityLabel(language.text("Signing In"))
                    } else {
                        Text(verbatim: language.text("Sign In"))
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 31)
            }
            .buttonStyle(NeonButtonStyle(primary: true))
            .disabled(services.session.busy)
            .accessibilityIdentifier("sign-in-submit")

            BrowserLink(destination: URL(string: "https://www.themoviedb.org/signup")!) {
                Text(verbatim: language.text("Sign Up"))
                    .frame(maxWidth: .infinity, minHeight: 31)
            }
            .buttonStyle(NeonButtonStyle())
            .disabled(services.session.busy)
            .accessibilityHint(language.text("Opens the TMDB website"))
            .accessibilityIdentifier("sign-up")
        }
    }

    private func continueAsGuest() {
        focus = nil
        password = ""
        Task { await services.session.continueAsGuest() }
    }

    private func submit() {
        guard !services.session.busy else { return }
        guard username.nonBlank != nil, !password.isEmpty else {
            validation = "Enter your TMDB username and password."
            focus = username.nonBlank == nil ? .username : .password
            return
        }

        let submittedUsername = username
        let submittedPassword = password
        focus = nil
        validation = nil
        password = ""
        Task {
            await services.session.signIn(username: submittedUsername, password: submittedPassword)
            if services.session.account != nil { dismiss() }
        }
    }

    private func clearErrors() {
        validation = nil
        services.session.clearError()
    }
}

private struct AccessFieldStyle: ViewModifier {
    let isFocused: Bool

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(minHeight: 47)
            .background(Theater.background.opacity(0.75), in: .rect(cornerRadius: 13))
            .overlay {
                RoundedRectangle(cornerRadius: 13).strokeBorder(isFocused ? Theater.accent : Theater.edge)
            }
            .shadow(color: isFocused ? Theater.brightCyan.opacity(0.18) : .clear, radius: 7)
    }
}
