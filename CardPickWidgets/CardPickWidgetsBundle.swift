//
//  CardPickWidgetsBundle.swift
//  CardPickWidgets
//
//  The widgets CardPick offers on the Home Screen and Lock Screen.
//

import SwiftUI
import WidgetKit

@main
struct CardPickWidgetsBundle: WidgetBundle {
    var body: some Widget {
        SearchWidget()
        CategoryWidget()
        EverydayWidget()
    }
}
