//
//  HistoryView.swift
//  CardPick
//
//  Past searches. The list and repeat search are added with the Pick flow.
//

import SwiftUI

struct HistoryView: View {
    var body: some View {
        NavigationStack {
            EmptyStateView(systemImage: "clock.arrow.circlepath",
                           title: "No searches yet",
                           message: "Your recent picks will appear here for one-tap repeat.")
                .frame(maxHeight: .infinity)
                .screenBackground()
                .navigationTitle("History")
        }
    }
}
