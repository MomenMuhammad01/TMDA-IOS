import SwiftUI

struct PersonScreen: View {
    @Environment(AppServices.self) private var services
    @Environment(\.appLanguage) private var language
    @State private var model = DetailModel<PersonDetails>()
    let id: Int

    var body: some View {
        LoadPanel(model: model) { language in
            try await services.catalog.person(id, language: language)
        } content: { person in
            ScrollView {
                VStack(alignment: .leading, spacing: 25) {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .center, spacing: 20) {
                            profilePhoto(person)
                            identity(person)
                        }
                        VStack(alignment: .leading, spacing: 16) {
                            profilePhoto(person)
                            identity(person)
                        }
                    }
                    .padding(.horizontal, Theater.gutter)

                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeading(title: language.text("Biography"))
                        if let biography = person.biography?.nonBlank {
                            ExpandableBiography(text: biography)
                                .id(biography)
                        } else {
                            Text(verbatim: language.text("No biography available."))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, Theater.gutter)

                    if person.movies.isEmpty && person.television.isEmpty {
                        StateMessage(titleKey: "Filmography", bodyKey: "No credits available.", symbol: "film")
                    } else {
                        if !person.movies.isEmpty { filmography("Movies", items: person.movies) }
                        if !person.television.isEmpty { filmography("TV Shows", items: person.television) }
                    }
                }
                .padding(.top, 61)
                .padding(.bottom, Theater.gutter)
                .frame(maxWidth: Theater.maxWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {
            FloatingBackButton(identifier: "person-back")
                .frame(maxWidth: Theater.maxWidth, alignment: .leading)
                .padding(.horizontal, Theater.gutter)
                .padding(.top, 8)
        }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .theaterScreen()
    }

    private func profilePhoto(_ person: PersonDetails) -> some View {
        Artwork(path: person.profile, kind: .profile)
            .frame(width: 104, height: 145)
            .clipShape(.rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theater.edge) }
            .shadow(color: Theater.hotPink.opacity(0.22), radius: 11, y: 5)
    }

    private func identity(_ person: PersonDetails) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(verbatim: person.name ?? language.text("Unknown Person"))
                .font(.system(.title, design: .rounded, weight: .heavy))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("person-heading")
            if let department = person.department { Text(verbatim: department).foregroundStyle(.secondary) }
            if let birthday = language.date(person.birthday) {
                Label(birthday, systemImage: "calendar")
                    .accessibilityLabel(language.text("Birth Date"))
                    .accessibilityValue(birthday)
            }
            if let deathday = language.date(person.deathday) {
                Label(deathday, systemImage: "calendar")
                    .accessibilityLabel(language.text("Death Date"))
                    .accessibilityValue(deathday)
            }
            if let birthplace = person.birthplace { Label(birthplace, systemImage: "mappin") }
        }
        .font(.subheadline)
    }

    private func filmography(_ title: String, items: [CatalogItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading(title: language.text(title))
                .padding(.horizontal, Theater.gutter)
            PosterRail(items: items)
        }
    }
}
