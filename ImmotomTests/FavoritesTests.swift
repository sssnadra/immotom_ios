import Foundation
import SwiftData
import Testing

@testable import Immotom

@MainActor
struct FavoritesTests {

    // MARK: - Test Helpers

    private func makeContainer() throws -> ModelContainer {

        let configuration = ModelConfiguration(
            isStoredInMemoryOnly: true
        )

        return try ModelContainer(
            for: SavedListing.self,
            configurations: configuration
        )
    }

    private func withDefaults(
        _ test: (UserDefaults) throws -> Void
    ) throws {

        let suiteName =
            "FavoritesTests.\(UUID().uuidString)"

        let defaults = try #require(
            UserDefaults(suiteName: suiteName)
        )

        defer {
            defaults.removePersistentDomain(
                forName: suiteName
            )
        }

        try test(defaults)
    }

    // MARK: - SwiftData Tests

    @Test
    func favoriteCanBeSaved() throws {

        let container = try makeContainer()
        let context = container.mainContext

        let favorite = SavedListing(
            listingID: "1",
            title: "Moderne Wohnung mit Garten"
        )

        context.insert(favorite)

        try context.save()

        let result = try context.fetch(
            FetchDescriptor<SavedListing>()
        )

        #expect(result.count == 1)
        #expect(result.first?.listingID == "1")

        #expect(
            result.first?.title ==
            "Moderne Wohnung mit Garten"
        )
    }

    @Test
    func multipleFavoritesCanBeSaved() throws {

        let container = try makeContainer()
        let context = container.mainContext

        context.insert(
            SavedListing(
                listingID: "1",
                title: "Wohnung"
            )
        )

        context.insert(
            SavedListing(
                listingID: "2",
                title: "Haus"
            )
        )

        try context.save()

        let result = try context.fetch(
            FetchDescriptor<SavedListing>()
        )

        #expect(result.count == 2)

        #expect(
            Set(result.map(\.listingID)) ==
            Set(["1", "2"])
        )
    }

    @Test
    func favoriteCanBeRemoved() throws {

        let container = try makeContainer()
        let context = container.mainContext

        let favorite = SavedListing(
            listingID: "1",
            title: "Wohnung"
        )

        context.insert(favorite)

        try context.save()

        context.delete(favorite)

        try context.save()

        let result = try context.fetch(
            FetchDescriptor<SavedListing>()
        )

        #expect(result.isEmpty)
    }

    @Test
    func favoriteCanBeUpdated() throws {

        let container = try makeContainer()
        let context = container.mainContext

        let favorite = SavedListing(
            listingID: "1",
            title: "Alter Titel"
        )

        context.insert(favorite)

        try context.save()

        favorite.title = "Neuer Titel"

        try context.save()

        let result = try context.fetch(
            FetchDescriptor<SavedListing>()
        )

        #expect(result.count == 1)

        #expect(
            result.first?.title == "Neuer Titel"
        )
    }

    @Test
    func favoritesAreIdentifiedByID() throws {

        let container = try makeContainer()
        let context = container.mainContext

        context.insert(
            SavedListing(
                listingID: "1",
                title: "Wohnung in Linz"
            )
        )

        context.insert(
            SavedListing(
                listingID: "2",
                title: "Wohnung in Linz"
            )
        )

        try context.save()

        let result = try context.fetch(
            FetchDescriptor<SavedListing>()
        )

        #expect(result.count == 2)

        #expect(
            Set(result.map(\.listingID)) ==
            Set(["1", "2"])
        )
    }

    @Test
    func duplicateIDsDoNotCreateTwoFavorites() throws {

        let container = try makeContainer()
        let context = container.mainContext

        context.insert(
            SavedListing(
                listingID: "1",
                title: "Wohnung"
            )
        )

        try context.save()

        context.insert(
            SavedListing(
                listingID: "1",
                title: "Aktualisierte Wohnung"
            )
        )

        try context.save()

        let result = try context.fetch(
            FetchDescriptor<SavedListing>()
        )

        #expect(result.count == 1)
        #expect(result.first?.listingID == "1")
    }

    @Test
    func favoritesSurviveStoreReopening() throws {

        let directory = FileManager.default
            .temporaryDirectory
            .appendingPathComponent(
                UUID().uuidString,
                isDirectory: true
            )

        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )

        defer {
            try? FileManager.default.removeItem(
                at: directory
            )
        }

        let storeURL = directory
            .appendingPathComponent("favorites.store")

        let configuration = ModelConfiguration(
            url: storeURL
        )

        // Ersten Container öffnen und Favoriten speichern.

        do {
            let container = try ModelContainer(
                for: SavedListing.self,
                configurations: configuration
            )

            let context = container.mainContext

            context.insert(
                SavedListing(
                    listingID: "1",
                    title: "Wohnung"
                )
            )

            context.insert(
                SavedListing(
                    listingID: "2",
                    title: "Haus"
                )
            )

            try context.save()
        }

        // Neuen Container mit demselben Speicher öffnen.

        do {
            let container = try ModelContainer(
                for: SavedListing.self,
                configurations: configuration
            )

            let context = container.mainContext

            let result = try context.fetch(
                FetchDescriptor<SavedListing>()
            )

            #expect(result.count == 2)

            #expect(
                Set(result.map(\.listingID)) ==
                Set(["1", "2"])
            )

            let favorite = try #require(
                result.first {
                    $0.listingID == "1"
                }
            )

            context.delete(favorite)

            try context.save()
        }

        // Überprüfen, ob auch das Löschen persistent ist.

        do {
            let container = try ModelContainer(
                for: SavedListing.self,
                configurations: configuration
            )

            let result = try container.mainContext.fetch(
                FetchDescriptor<SavedListing>()
            )

            #expect(result.count == 1)
            #expect(result.first?.listingID == "2")
        }
    }

    // MARK: - TipKit Tests

    @Test
    func hintAppearsOnFifthLaunchAndOnlyOnce() throws {

        try withDefaults { defaults in

            for expectedCount in 1...4 {

                let store = FavoritesStore(
                    defaults: defaults
                )

                store.registerLaunch()

                #expect(
                    store.launchCount == expectedCount
                )

                #expect(!store.shouldShowHint)
            }

            let fifthLaunch = FavoritesStore(
                defaults: defaults
            )

            fifthLaunch.registerLaunch()

            #expect(fifthLaunch.shouldShowHint)

            fifthLaunch.markHintPresented()

            #expect(fifthLaunch.shouldShowHint)

            fifthLaunch.dismissHint()

            #expect(!fifthLaunch.shouldShowHint)

            let sixthLaunch = FavoritesStore(
                defaults: defaults
            )

            sixthLaunch.registerLaunch()

            #expect(!sixthLaunch.shouldShowHint)
        }
    }

    @Test
    func repeatedViewTasksDoNotCountAsLaunches() throws {

        try withDefaults { defaults in

            let store = FavoritesStore(
                defaults: defaults
            )

            for _ in 1...10 {
                store.registerLaunch()
            }

            #expect(store.launchCount == 1)
            #expect(!store.shouldShowHint)
        }
    }

    @Test
    func unseenHintRemainsAvailableAfterFifthLaunch() throws {

        try withDefaults { defaults in

            for _ in 1...5 {

                FavoritesStore(
                    defaults: defaults
                )
                .registerLaunch()
            }

            let nextLaunch = FavoritesStore(
                defaults: defaults
            )

            nextLaunch.registerLaunch()

            #expect(nextLaunch.shouldShowHint)

            nextLaunch.markHintPresented()

            let afterPresentation = FavoritesStore(
                defaults: defaults
            )

            afterPresentation.registerLaunch()

            #expect(
                !afterPresentation.shouldShowHint
            )
        }
    }

    // MARK: - Repository Tests

    @Test
    func favoriteLookupIsIndependentOfSearchFilters() async throws {

        let repository = DemoListingsRepository()

        let listings = try await repository.listings(
            ids: ["1", "3", "missing"]
        )

        #expect(
            Set(listings.map(\.id)) ==
            Set(["1", "3"])
        )

        let empty = try await repository.listings(
            ids: []
        )

        #expect(empty.isEmpty)
    }
    @Test
    func hintDoesNotAppearAfterSavingFavorite() throws {
        try withDefaults { defaults in

            let firstLaunch = FavoritesStore(
                defaults: defaults
            )

            firstLaunch.registerLaunch()
            firstLaunch.markFavoriteSaved()

            for _ in 2...5 {

                let store = FavoritesStore(
                    defaults: defaults
                )

                store.registerLaunch()

                #expect(store.hasEverSavedFavorite)
                #expect(!store.shouldShowHint)
            }
        }
    }
    @Test
    func savingFavoriteDisablesHint() throws {

        try withDefaults { defaults in

            for _ in 1...4 {
                FavoritesStore(defaults: defaults)
                    .registerLaunch()
            }

            let store = FavoritesStore(
                defaults: defaults
            )

            store.registerLaunch()

            #expect(store.shouldShowHint)

            store.markFavoriteSaved()

            #expect(store.hasEverSavedFavorite)
            #expect(!store.shouldShowHint)
        }
    }
    @Test
    func favoriteUsageSurvivesAppRestart() throws {

        try withDefaults { defaults in

            let firstStore = FavoritesStore(
                defaults: defaults
            )

            firstStore.markFavoriteSaved()

            let secondStore = FavoritesStore(
                defaults: defaults
            )

            #expect(secondStore.hasEverSavedFavorite)
        }
    }

}
