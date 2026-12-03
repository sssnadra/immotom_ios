//
//  SavedListing.swift
//  Immotom
//
//  Created by Vanessa Berger on 03.12.26.
//
import Foundation
import SwiftData

@Model
final class SavedListing {

    @Attribute(.unique)
    var listingID: String

    var title: String

    init(listingID: String, title: String) {
        self.listingID = listingID
        self.title = title
    }
}
