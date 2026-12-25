//
//  Components.swift
//  CardPick
//
//  Small reusable building blocks: surface cards, section headers, chips,
//  warnings and empty states.
//

import SwiftUI

// MARK: - Surface card

/// The rounded container used for most content blocks: graphite normally,
/// forest green with a lime outline when highlighted (for example the best card).
struct SurfaceCardModifier: ViewModifier {
    var isHighlighted = false
    var padding: CGFloat = Spacing.l

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
                    .fill(isHighlighted
                          ? AnyShapeStyle(LinearGradient(colors: [Theme.surfaceHighlight, Theme.forest],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                          : AnyShapeStyle(Theme.surface))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
                    .strokeBorder(isHighlighted ? Theme.accent : Theme.graphiteBorder,
                                  lineWidth: isHighlighted ? 1.5 : 1)
            )
    }
}

extension View {
    func surfaceCard(isHighlighted: Bool = false, padding: CGFloat = Spacing.l) -> some View {
        modifier(SurfaceCardModifier(isHighlighted: isHighlighted, padding: padding))
    }

    /// Fills the whole screen with the app background, with a soft green light at the top.
    func screenBackground() -> some View {
        background {
            Theme.background
                .overlay(alignment: .top) {
                    LinearGradient(colors: [Theme.surfaceHighlight.opacity(0.7), .clear],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: 320)
                }
                .ignoresSafeArea()
        }
    }

    /// The side margins used by every screen. These are the system's own margins, so
    /// content lines up with the navigation title on every iPhone size.
    func screenMargins() -> some View {
        scenePadding(.horizontal)
    }

    /// Lets a scrolling list fade out at the bottom instead of being cut off above a button.
    func fadingBottomEdge(height: CGFloat = 24) -> some View {
        mask {
            VStack(spacing: 0) {
                Rectangle()
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: height)
            }
        }
    }

    /// Shows the view as is when it fits, and inside a scroll view when it doesn't
    /// (small iPhones or very large text sizes).
    func scrollsWhenNeeded() -> some View {
        ViewThatFits(in: .vertical) {
            self
            // The fade shows that there is more to read. The margin keeps the last line clear of it.
            ScrollView { self }
                .contentMargins(.bottom, 24, for: .scrollContent)
                .fadingBottomEdge()
        }
    }

    /// Large titles on iPhone; inline titles on wide screens, where a large title
    /// would sit far to the left of the centered content.
    func adaptiveTitleDisplayMode() -> some View {
        modifier(AdaptiveTitleDisplayMode())
    }

    /// Centers scrolling content at a readable width on wide screens such as iPad.
    /// On iPhone in portrait this changes nothing.
    func readableContentWidth() -> some View {
        modifier(ReadableContentMargins())
    }
}

private struct AdaptiveTitleDisplayMode: ViewModifier {
    @Environment(\.horizontalSizeClass) private var sizeClass

    func body(content: Content) -> some View {
        content.navigationBarTitleDisplayMode(sizeClass == .regular ? .inline : .large)
    }
}

/// Adds side margins to scroll views and lists when the screen is wider than
/// `Layout.readableWidth`. It measures the available width with a GeometryReader.
private struct ReadableContentMargins: ViewModifier {
    @State private var containerWidth: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, max(0, (containerWidth - Layout.readableWidth) / 2), for: .scrollContent)
            .background {
                GeometryReader { proxy in
                    Color.clear
                        .onAppear { containerWidth = proxy.size.width }
                        .onChange(of: proxy.size.width) { _, newWidth in containerWidth = newWidth }
                }
            }
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .tracking(0.8)
                .foregroundStyle(Theme.textSecondary)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        // A full-size tap target without making the header taller.
                        .padding(.vertical, Spacing.m)
                        .padding(.leading, Spacing.l)
                        .contentShape(Rectangle())
                }
                .padding(.vertical, -Spacing.m)
            }
        }
    }
}

// MARK: - Chip

/// A small capsule label, for example a category or a filter.
struct ChipLabel: View {
    let title: String
    var systemImage: String?
    /// A small symbol after the text, for example an arrow on a chip that opens a list.
    var trailingImage: String?
    var isSelected = false

    var body: some View {
        HStack(spacing: Spacing.s) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(isSelected ? Theme.onAccent : Theme.accent)
            }
            Text(title)
                .font(.subheadline.weight(.semibold))
            if let trailingImage {
                Image(systemName: trailingImage)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .foregroundStyle(isSelected ? Theme.onAccent : Theme.textPrimary)
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s - 1)
        .background(Capsule().fill(isSelected ? Theme.accent : Theme.surface))
        .overlay(Capsule().strokeBorder(isSelected ? Color.clear : Theme.border, lineWidth: 1))
    }
}

// MARK: - Labels in a list

/// Gives every icon the same width, so the text of stacked labels lines up.
struct AlignedLabelStyle: LabelStyle {
    @ScaledMetric(relativeTo: .subheadline) private var iconWidth = 20

    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
            configuration.icon
                .frame(width: iconWidth)
            configuration.title
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

extension LabelStyle where Self == AlignedLabelStyle {
    static var aligned: AlignedLabelStyle { AlignedLabelStyle() }
}

// MARK: - Warning

/// An amber line of text that flags a condition, such as a spending cap.
struct WarningLabel: View {
    let text: String
    var systemImage = "exclamationmark.triangle.fill"

    var body: some View {
        Label {
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: systemImage)
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(Theme.warning)
    }
}

// MARK: - Empty state

/// A friendly message shown when a screen has nothing to display yet.
struct EmptyStateView: View {
    let systemImage: String
    /// Shows the empty wallet drawing instead of the symbol.
    var showsWallet = false
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: Spacing.l) {
            if showsWallet {
                WalletPocket()
                    .frame(width: 200, height: 200 * 0.48)
                    .padding(.bottom, Spacing.s)
            } else {
                Image(systemName: systemImage)
                    .font(.title.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 76, height: 76)
                    .background(Circle().fill(Theme.surface))
                    .overlay(Circle().strokeBorder(Theme.graphiteBorder, lineWidth: 1))
                    // Decoration-sized: the text below carries the message.
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .accessibilityHidden(true)
            }

            VStack(spacing: Spacing.s) {
                Text(title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.primary)
                    .frame(maxWidth: 240)
                    .padding(.top, Spacing.s)
            }
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity)
        .entrance()
    }
}
