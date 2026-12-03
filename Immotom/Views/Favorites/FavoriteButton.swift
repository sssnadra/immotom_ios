
import SwiftUI
import SwiftData
import TipKit

struct FavoriteButton: View {

    // MARK: - Environment

    @Environment(FavoritesStore.self)
    private var favorites

    @Environment(\.modelContext)
    private var modelContext

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    // MARK: - SwiftData

    @Query
    private var savedListings: [SavedListing]

    // MARK: - Properties

    let listingID: String
    let listingTitle: String

    var showsTip = true

    // MARK: - State

    @State private var animationTrigger = 0
    @State private var isTipPresented = false

    @State private var showSaveError = false
    @State private var saveErrorMessage = ""

    private let favoriteTip = FavoriteTip()

    // MARK: - Favorite State

    private var existingFavorite: SavedListing? {
        savedListings.first {
            $0.listingID == listingID
        }
    }

    private var isFavorite: Bool {
        existingFavorite != nil
    }

    // MARK: - View

    var body: some View {
        Button {
            toggleFavorite()
        } label: {
            Image(
                systemName: isFavorite
                    ? "star.fill"
                    : "star"
            )
            .font(.title3.bold())
            .symbolEffect(
                .bounce,
                value: animationTrigger
            )
            .symbolEffectsRemoved(reduceMotion)
            .frame(
                minWidth: 44,
                minHeight: 44
            )
            .foregroundStyle(.primary)
            .background(
                Color(.systemBackground),
                in: Circle()
            )
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .popoverTip(
            showsTip &&
            favorites.shouldShowHint &&
            savedListings.isEmpty
                ? favoriteTip
                : nil,
            isPresented: $isTipPresented,
            arrowEdge: .top
        )
        .onChange(of: isTipPresented) {
            wasPresented, isPresented in

            if isPresented {
                favorites.markHintPresented()
            } else if wasPresented {
                favorites.dismissHint()
            }
        }
        .accessibilityLabel(
            VoiceOverLabels.favoriteAction(
                title: listingTitle,
                isFavorite: isFavorite
            )
        )
        .accessibilityValue(
            VoiceOverLabels.favoriteState(isFavorite)
        )
        .accessibilityIdentifier(
            "favorite-\(listingID)"
        )
        .alert(
            "Favorit konnte nicht gespeichert werden",
            isPresented: $showSaveError
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saveErrorMessage)
        }
    }

    // MARK: - SwiftData Actions

    private func toggleFavorite() {

        let isAddingFavorite = existingFavorite == nil

        if let existingFavorite {
            modelContext.delete(existingFavorite)
        } else {
            let savedListing = SavedListing(
                listingID: listingID,
                title: listingTitle
            )

            modelContext.insert(savedListing)
        }

        do {
            try modelContext.save()

            if isTipPresented {
                favoriteTip.invalidate(
                    reason: .actionPerformed
                )

                favorites.dismissHint()
            }

            if isAddingFavorite {
                favorites.markFavoriteSaved()
            }

            if !reduceMotion {
                animationTrigger += 1
            }

        } catch {
            modelContext.rollback()

            saveErrorMessage =
                error.localizedDescription

            showSaveError = true
        }
    }

}
