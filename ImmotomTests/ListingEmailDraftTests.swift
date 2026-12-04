import Foundation
import Testing
@testable import Immotom

struct ListingEmailDraftTests {
    @Test(arguments: ["", "  ", "-", "missing-at", "@example.at", "office@", "a@example.at,b@example.at", "a@example.at\nBcc: other@example.at"])
    func rejectsUnavailableOrUnsafeRecipients(_ address: String) {
        #expect(ListingEmailDraft(contactEmail: address, listingTitle: "Wohnung", listingID: "42") == nil)
    }

    @Test func preparesInquiryAndEncodesSpecialCharacters() throws {
        let draft = try #require(ListingEmailDraft(
            contactEmail: "  office+wohnungen@example.at  ",
            listingTitle: "Schöne Wohnung & Balkon? #1",
            listingID: "42"
        ))
        #expect(draft.recipient == "office+wohnungen@example.at")
        #expect(draft.subject.contains("Schöne Wohnung & Balkon? #1"))
        #expect(draft.subject.contains("42"))
        #expect(draft.body.contains("Besichtigungstermin"))
        #expect(draft.body.contains("42"))
        let url = try #require(draft.mailtoURL)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(components.scheme == "mailto")
        #expect(components.path == draft.recipient)
        #expect(components.queryItems?.first(where: { $0.name == "subject" })?.value == draft.subject)
        #expect(components.queryItems?.first(where: { $0.name == "body" })?.value == draft.body)
    }
}
