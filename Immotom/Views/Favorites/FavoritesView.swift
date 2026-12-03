
import SwiftUI
import SwiftData

struct FavoritesView: View {

    // MARK: - Environment

    @EnvironmentObject
    private var env: AppEnvironment

    // MARK: - SwiftData

    @Query(sort: \SavedListing.title)
    private var savedListings: [SavedListing]

    // MARK: - Properties

    @Binding var selectedTab: String

    // MARK: - State

    @State private var listings: [Listing] = []
    @State private var isLoading = true
    @State private var didFail = false

    // MARK: - Computed Properties

    private var favoriteIDs: Set<String> {
        Set(savedListings.map(\.listingID))
    }

    // MARK: - View

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {

                    Text("Favoriten")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .padding(.top)

                    if savedListings.isEmpty {
                        emptyFavoritesView
                    } else {

                        if isLoading {
                            ProgressView(
                                "Favoriten werden geladen"
                            )
                        }

                        if didFail {
                            offlineNotice
                        }

                        ForEach(savedListings) { savedListing in

                            if let listing = listings.first(
                                where: {
                                    $0.id == savedListing.listingID
                                }
                            ) {
                                ListingCardView(
                                    listing: listing
                                )
                            } else {
                                localFavoriteCard(
                                    savedListing
                                )
                            }
                        }
                    }
                }
                .padding(.bottom)
            }
            .background(Color(.systemBackground))
            .task(id: favoriteIDs) {
                await loadFavorites()
            }
        }
    }

    // MARK: - Empty State

    private var emptyFavoritesView: some View {
        VStack(spacing: 16) {

            ContentUnavailableView(
                "Keine Favoriten gespeichert",
                systemImage: "star",
                description: Text(
                    "Tippe bei einer Immobilie auf den Stern, um sie hier wiederzufinden."
                )
            )

            Button {
                selectedTab = "Suche"
            } label: {
                Text("Immobilien suchen")
                    .frame(
                        minWidth: 44,
                        minHeight: 44
                    )
            }
            .buttonStyle(.bordered)
        }
    }

    // MARK: - Offline Notice

    private var offlineNotice: some View {
        VStack(spacing: 8) {

            Label(
                "Inseratsdaten nicht verfügbar",
                systemImage: "wifi.slash"
            )
            .font(.headline)

            Text(
                "Deine lokal gespeicherten Favoriten werden weiterhin angezeigt."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            Button {
                Task {
                    await loadFavorites()
                }
            } label: {
                Text("Erneut versuchen")
                    .frame(
                        minWidth: 44,
                        minHeight: 44
                    )
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            Color(.secondarySystemBackground),
            in: RoundedRectangle(cornerRadius: 16)
        )
        .padding(.horizontal)
    }

    // MARK: - Local Favorite Card

    private func localFavoriteCard(
        _ savedListing: SavedListing
    ) -> some View {

        HStack(spacing: 16) {

            Image(systemName: "house")
                .font(.title)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            VStack(
                alignment: .leading,
                spacing: 6
            ) {

                Text(savedListing.title)
                    .font(.headline)

                Label(
                    "Lokal gespeichert",
                    systemImage: "internaldrive"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            FavoriteButton(
                listingID: savedListing.listingID,
                listingTitle: savedListing.title,
                showsTip: false
            )
        }
        .padding()
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .background(
            Color(.secondarySystemBackground),
            in: RoundedRectangle(cornerRadius: 20)
        )
        .padding(.horizontal)
        .accessibilityElement(children: .contain)
    }

    // MARK: - Load Favorites

    private func loadFavorites() async {

        let requestedIDs = favoriteIDs

        guard !requestedIDs.isEmpty else {
            listings = []
            isLoading = false
            didFail = false
            return
        }

        isLoading = true
        didFail = false

        do {
            let result = try await env
                .listingsRepository
                .listings(ids: requestedIDs)

            guard !Task.isCancelled,
                  requestedIDs == favoriteIDs
            else {
                return
            }

            listings = result
            isLoading = false

        } catch {
            guard !Task.isCancelled,
                  requestedIDs == favoriteIDs
            else {
                return
            }

            listings = []
            didFail = true
            isLoading = false
        }
    }
}

// MARK: - Preview

#Preview {
    FavoritesView(
        selectedTab: .constant("Favoriten")
    )
    .environmentObject(
        AppEnvironment(useDemoData: true)
    )
    .environment(FavoritesStore())
    .modelContainer(
        for: SavedListing.self,
        inMemory: true
    )
}
