//
//  CardPickApp.swift
//  CardPick
//
//  The app's entry point. It creates the shared objects and shows RootView.
//

import SwiftUI

@main
struct CardPickApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
    }
}
