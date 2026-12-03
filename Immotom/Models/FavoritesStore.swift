
import Foundation
import Observation

/// Verwaltet die App-Starts und den einmaligen
/// Hinweis zur Favoritenfunktion.
///
/// Die Favoriten selbst werden über SwiftData gespeichert.
@MainActor
@Observable
final class FavoritesStore {

    private(set) var launchCount: Int
    private(set) var shouldShowHint = false
    private(set) var hasEverSavedFavorite: Bool

    private let defaults: UserDefaults
    private var didRegisterLaunch = false

    private enum Keys {
        static let launches = "favorites.launchCount"
        static let hintShown = "favorites.hintShown"
        static let hasEverSavedFavorite = "favorites.hasEverSavedFavorite"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        launchCount = defaults.integer(
            forKey: Keys.launches
        )

        hasEverSavedFavorite = defaults.bool(
            forKey: Keys.hasEverSavedFavorite
        )
    }

    /// Zählt jeden App-Start nur einmal.
    func registerLaunch() {
        guard !didRegisterLaunch else { return }

        didRegisterLaunch = true

        launchCount = min(max(launchCount, 0), 4) + 1

        defaults.set(
            launchCount,
            forKey: Keys.launches
        )

        shouldShowHint =
            launchCount >= 5 &&
            !defaults.bool(forKey: Keys.hintShown) &&
            !hasEverSavedFavorite
    }

    /// Merkt sich, dass die Favoritenfunktion
    /// bereits erfolgreich verwendet wurde.
    func markFavoriteSaved() {
        hasEverSavedFavorite = true

        defaults.set(
            true,
            forKey: Keys.hasEverSavedFavorite
        )

        shouldShowHint = false
    }

    /// Erst die tatsächliche Anzeige verbraucht
    /// den Hinweis, nicht das Starten der App.
    func markHintPresented() {
        guard shouldShowHint else { return }

        defaults.set(
            true,
            forKey: Keys.hintShown
        )
    }

    func dismissHint() {
        defaults.set(
            true,
            forKey: Keys.hintShown
        )

        shouldShowHint = false
    }
}
