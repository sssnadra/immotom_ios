import Foundation

struct ListingEmailDraft: Identifiable {
    let id = UUID()
    let recipient: String
    let subject: String
    let body: String

    init?(contactEmail: String, listingTitle: String, listingID: String) {
        let address = contactEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = address.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty,
              !address.contains(where: { $0.isWhitespace }),
              !address.contains(where: { ",;<>?&#".contains($0) }) else {
            return nil
        }
        recipient = address
        subject = String(localized: "Anfrage zu \(listingTitle) – \(listingID)")
        body = String(localized: "Guten Tag,\n\nich interessiere mich für die Immobilie „\(listingTitle)“ (Objektnummer: \(listingID)) und würde gerne einen Besichtigungstermin vereinbaren.\n\nMit freundlichen Grüßen")
    }

    var mailtoURL: URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = recipient
        components.queryItems = [
            URLQueryItem(name: "subject", value: subject),
            URLQueryItem(name: "body", value: body)
        ]
        return components.url
    }
}
