//
//  RootView.swift
//  CardPick
//
//  The first view of the app. It will decide between onboarding and the main tabs.
//  Until navigation is built, it shows the design system gallery.
//

import SwiftUI

struct RootView: View {
    var body: some View {
        DesignSystemGallery()
    }
}

#Preview {
    RootView()
}
