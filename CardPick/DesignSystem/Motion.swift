//
//  Motion.swift
//  CardPick
//
//  The app's shared animations: content easing in, a shine across card art,
//  cards settling while scrolling, and loading placeholders.
//  Movement is left out when the user turns on Reduce Motion.
//

import SwiftUI

enum Motion {
    /// Used for content that appears or moves.
    static let gentle = Animation.spring(response: 0.45, dampingFraction: 0.86)
    /// Used for small controls that respond to a tap.
    static let quick = Animation.spring(response: 0.3, dampingFraction: 0.75)
}

// MARK: - Entrance

/// Fades content in while it rises a few points, the first time it is shown.
private struct EntranceModifier: ViewModifier {
    let order: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShown = false

    /// Items further down start a little later. Long lists stop waiting after a few
    /// items, so rows reached by scrolling appear right away.
    private var delay: Double { order <= 8 ? Double(order) * 0.04 : 0 }

    func body(content: Content) -> some View {
        content
            .opacity(isShown || reduceMotion ? 1 : 0)
            .offset(y: isShown || reduceMotion ? 0 : 14)
            .onAppear {
                guard !isShown else { return }
                withAnimation(Motion.gentle.delay(delay)) { isShown = true }
            }
    }
}

// MARK: - Card shine

/// A band of light that crosses card art once, like tilting a real card.
private struct CardShineModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasCrossed = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if !reduceMotion {
                    GeometryReader { proxy in
                        let width = proxy.size.width
                        LinearGradient(colors: [.clear, .white.opacity(0.35), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: width * 0.45, height: proxy.size.height * 1.8)
                            .rotationEffect(.degrees(20))
                            .offset(x: hasCrossed ? width * 1.3 : -width * 0.8, y: -proxy.size.height * 0.4)
                            .frame(width: width, height: proxy.size.height, alignment: .topLeading)
                            .clipShape(RoundedRectangle(cornerRadius: width * 0.055, style: .continuous))
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .onAppear {
                guard !hasCrossed else { return }
                withAnimation(.easeInOut(duration: 0.9).delay(0.35)) { hasCrossed = true }
            }
    }
}

// MARK: - Scrolling

/// Shrinks and dims content slightly as it enters or leaves the screen.
private struct ScrollSettleModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let isEnabled = !reduceMotion
        content.scrollTransition(.interactive.threshold(.visible(0.2))) { view, phase in
            view
                .scaleEffect(isEnabled && !phase.isIdentity ? 0.94 : 1)
                .opacity(isEnabled && !phase.isIdentity ? 0.6 : 1)
        }
    }
}

// MARK: - Skeleton

/// A gray placeholder shown where content is about to load.
struct SkeletonBlock: View {
    var width: CGFloat?
    var height: CGFloat = 14
    var cornerRadius: CGFloat = 6

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Theme.surfaceRaised)
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : nil)
    }
}

/// Sweeps a soft highlight across placeholders to show that work is in progress.
private struct ShimmerModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let duration = 1.4

    func body(content: Content) -> some View {
        content.overlay {
            if !reduceMotion {
                TimelineView(.animation) { timeline in
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    let progress = time.truncatingRemainder(dividingBy: duration) / duration
                    GeometryReader { proxy in
                        LinearGradient(colors: [.clear, .white.opacity(0.08), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: proxy.size.width * 0.6)
                            .offset(x: proxy.size.width * (progress * 1.6 - 0.6))
                    }
                }
                // Only the placeholders catch the light, not the gaps between them.
                .mask(content)
                .allowsHitTesting(false)
            }
        }
    }
}

// MARK: - Zoom navigation

extension View {
    /// Eases the view in the first time it appears. Higher orders start later.
    func entrance(_ order: Int = 0) -> some View { modifier(EntranceModifier(order: order)) }

    /// Runs one shine across card art when it appears.
    func cardShine() -> some View { modifier(CardShineModifier()) }

    /// Makes cards settle into place while scrolling.
    func scrollSettle() -> some View { modifier(ScrollSettleModifier()) }

    /// Animates placeholders while content loads.
    func shimmer() -> some View { modifier(ShimmerModifier()) }

    /// Marks the card that a detail screen grows out of. Before iOS 18 the normal push is used.
    @ViewBuilder
    func zoomSource(id: String, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) {
            matchedTransitionSource(id: id, in: namespace)
        } else {
            self
        }
    }

    @ViewBuilder
    func zoomDestination(id: String, in namespace: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) {
            navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            self
        }
    }
}
