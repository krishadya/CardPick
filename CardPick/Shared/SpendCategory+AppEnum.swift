//
//  SpendCategory+AppEnum.swift
//  CardPick
//
//  Lets Siri, Shortcuts and the widget settings show the spending categories.
//  The names repeat SpendCategory.displayName because the system reads them
//  when the app is built, so they must be written out here.
//

import AppIntents

extension SpendCategory: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Category"

    static let caseDisplayRepresentations: [SpendCategory: DisplayRepresentation] = [
        .dining: "Dining",
        .groceries: "Groceries",
        .gas: "Gas",
        .evCharging: "EV charging",
        .onlineShopping: "Online shopping",
        .travel: "Travel",
        .transit: "Transit & rideshare",
        .streaming: "Streaming",
        .entertainment: "Entertainment",
        .drugstores: "Drugstores",
        .warehouseClub: "Wholesale clubs",
        .superstore: "Superstores",
        .departmentStore: "Department stores",
        .homeImprovement: "Home improvement",
        .shopping: "Shopping & retail",
        .utilities: "Utilities & phone",
        .other: "Everything else",
    ]
}
