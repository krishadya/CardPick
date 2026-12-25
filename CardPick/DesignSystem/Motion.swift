//
//  Motion.swift
//  CardPick
//
//  The app's shared animations: content easing in, a shine across card art,
//  cards flipping and settling while scrolling, and loading placeholders.
//  Movement is left out when the user turns on Reduce Motion.
//

import SwiftUI

enum Motion {
    /// Used for content that appears or moves.
    static let gentle = Animation.spring(response: 0.45, dampingFraction: 0.86)
    /// Used for small controls that respond to a tap.
    static let quick = Animation.spring(response: 0.3, dampingFraction: 0.75)
    /// Used when a card moves like an object: dropping into the wallet or rising out of it.
    static let lift = Animation.spring(response: 0.6, dampingFraction: 0.74)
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

/// A band of light that crosses card art once each time it becomes active,
/// like tilting a real card.
private struct CardShineModifier: ViewModifier {
    let isActive: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var crossings = 0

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
                            .keyframeAnimator(initialValue: -0.8, trigger: crossings) { band, position in
                                band.offset(x: width * position, y: -proxy.size.height * 0.4)
                            } keyframes: { _ in
                                LinearKeyframe(-0.8, duration: 0.3)
                                CubicKeyframe(1.3, duration: 0.9)
                            }
                            .frame(width: width, height: proxy.size.height, alignment: .topLeading)
                            .clipShape(RoundedRectangle(cornerRadius: width * 0.055, style: .continuous))
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .onChange(of: isActive, initial: true) {
                if isActive { crossings += 1 }
            }
    }
}

// MARK: - Card flip

/// Turns card art over when a different card takes its place. With Reduce Motion it only fades.
struct CardFlipTransition: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content.modifier(CardFlipModifier(turn: phase.value))
    }
}

private struct CardFlipModifier: ViewModifier {
    /// -1 before the card appears, 0 while it is shown, 1 after it leaves.
    let turn: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(reduceMotion ? 0 : turn * 80), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            .opacity(turn == 0 ? 1 : 0)
    }
}

// MARK: - Scrolling

/// Tips content back slightly as it enters or leaves the screen, like cards in a stand.
private struct ScrollSettleModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let isEnabled = !reduceMotion
        content.scrollTransition(.interactive.threshold(.visible(0.2))) { view, phase in
            view
                .scaleEffect(isEnabled && !phase.isIdentity ? 0.95 : 1)
                .rotation3DEffect(.degrees(isEnabled ? phase.value * -10 : 0), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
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

    /// Runs one shine across card art when it appears, or each time `isActive` turns true.
    func cardShine(isActive: Bool = true) -> some View { modifier(CardShineModifier(isActive: isActive)) }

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
