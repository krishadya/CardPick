//
//  PickView.swift
//  CardPick
//
//  The home screen. Merchant search, category tiles and recent searches
//  are added in the next step.
//

import SwiftUI

struct PickView: View {
    var body: some View {
        NavigationStack {
            EmptyStateView(systemImage: "sparkles",
                           title: "Recommendations are next",
                           message: "Merchant search and card picks are being built.")
                .frame(maxHeight: .infinity)
                .screenBackground()
                .navigationTitle("Pick")
        }
    }
}
