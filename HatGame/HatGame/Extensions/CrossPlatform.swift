//
//  CrossPlatform.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 08.06.26.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - Navigation title
/// How a screen shows its navigation title on iOS and visionOS.
enum NavigationTitleDisplay {
    /// Small and centered in the bar: task screens and flow steps.
    case inline
    /// The large title that collapses on scroll: top-level destinations such
    /// as Settings (HIG navigation-bars.md).
    case large
}

// MARK: - Navigation title display
extension View {
    /// Applies an inline navigation-bar title on iOS and visionOS. A no-op on
    /// macOS, which has no navigation-bar title display mode.
    func inlineNavigationTitle() -> some View {
        navigationTitleDisplay(.inline)
    }

    /// Applies the title display mode on iOS and visionOS. A no-op on macOS,
    /// which shows the title in the window toolbar.
    @ViewBuilder
    func navigationTitleDisplay(_ display: NavigationTitleDisplay) -> some View {
        #if !os(macOS)
        switch display {
        case .inline:
            navigationBarTitleDisplayMode(.inline)
        case .large:
            navigationBarTitleDisplayMode(.large)
        }
        #else
        self
        #endif
    }
}

// MARK: - Navigation subtitle
extension View {
    /// A line under the navigation title on iOS and macOS. A no-op on
    /// visionOS, whose window bar has no subtitle.
    @ViewBuilder
    func crossPlatformNavigationSubtitle(_ subtitle: String) -> some View {
        #if os(visionOS)
        self
        #else
        navigationSubtitle(subtitle)
        #endif
    }
}

// MARK: - List edit mode
extension View {
    /// Drives SwiftUI's list edit mode from a Bool on iOS and visionOS (for
    /// reordering and multi-delete). A no-op on macOS, where lists are directly
    /// reorderable.
    @ViewBuilder
    func editModeEnvironment(isEditing: Binding<Bool>) -> some View {
        #if !os(macOS)
        environment(\.editMode, Binding(
            get: { isEditing.wrappedValue ? .active : .inactive },
            set: { isEditing.wrappedValue = ($0 == .active) }
        ))
        #else
        self
        #endif
    }
}

// MARK: - List and navigation chrome
extension View {
    /// An inset-grouped list on iOS, an inset list on macOS (no inset-grouped).
    @ViewBuilder
    func groupedListStyle() -> some View {
        #if os(macOS)
        listStyle(.inset)
        #else
        listStyle(.insetGrouped)
        #endif
    }

    /// Hides the navigation bar on iOS and visionOS while `hidden` is true. A
    /// no-op on macOS, which has no navigation bar to hide.
    @ViewBuilder
    func hidesNavigationBar(_ hidden: Bool) -> some View {
        #if !os(macOS)
        toolbar(hidden ? .hidden : .automatic, for: .navigationBar)
        #else
        self
        #endif
    }
}

// MARK: - Glass button styles
extension View {
    /// The Liquid Glass button style. visionOS has no `.glass` style (its
    /// windows are already glass), so there it is the bordered style.
    @ViewBuilder
    func glassButtonStyle() -> some View {
        #if os(visionOS)
        buttonStyle(.bordered)
        #else
        buttonStyle(.glass)
        #endif
    }

    /// The prominent Liquid Glass button style; bordered-prominent on visionOS.
    @ViewBuilder
    func glassProminentButtonStyle() -> some View {
        #if os(visionOS)
        buttonStyle(.borderedProminent)
        #else
        buttonStyle(.glassProminent)
        #endif
    }
}

// MARK: - Glass controls in content
extension View {
    /// A round Liquid Glass button for an icon action inside content, such as
    /// a shuffle beside a heading. Prominent for the one action a field or
    /// card leads to, such as adding the word just typed.
    @ViewBuilder
    func glassIconButtonStyle(isProminent: Bool = false) -> some View {
        Group {
            if isProminent {
                glassProminentButtonStyle()
            } else {
                glassButtonStyle()
            }
        }
        .buttonBorderShape(.circle)
        .controlSize(.large)
    }

    /// A Liquid Glass surface for something that floats above content, such
    /// as the disc over the shuffle. Interactive when it responds to touch;
    /// `tint` colors the glass, as for a selected choice. Glass follows Reduce
    /// Transparency and Increase Contrast by itself. visionOS has no
    /// `glassEffect` (its windows are already glass), so there it is the
    /// regular material.
    @ViewBuilder
    func glassSurface(in shape: some Shape, isInteractive: Bool = false, tint: Color? = nil) -> some View {
        #if os(visionOS)
        background {
            shape.fill(.regularMaterial)
                .overlay { shape.fill(tint ?? .clear) }
        }
        #else
        glassEffect(isInteractive ? .regular.tint(tint).interactive() : .regular.tint(tint), in: shape)
        #endif
    }
}

// MARK: - Glass morph
extension View {
    /// Morphs this view's glass into the glass with the same `id` that
    /// replaces it, inside one `GlassContainer`. visionOS has no glass
    /// effects, so there it is a matched-geometry move.
    @ViewBuilder
    func glassMorphID(_ id: String, in namespace: Namespace.ID) -> some View {
        #if os(visionOS)
        matchedGeometryEffect(id: id, in: namespace)
        #else
        glassEffectID(id, in: namespace)
        #endif
    }
}

// MARK: - 3D rotation
/// The axis a `perspectiveRotation` turns around.
struct RotationAxis {
    let x: CGFloat
    let y: CGFloat
    /// The z component, toward the viewer.
    let depth: CGFloat

    init(x: CGFloat = 0, y: CGFloat = 0, depth: CGFloat = 0) {
        self.x = x
        self.y = y
        self.depth = depth
    }
}

// MARK: - Perspective rotation
extension View {
    /// `rotation3DEffect` drawn in perspective. visionOS renders real depth
    /// and deprecates `perspective`, so there it rotates around the center
    /// without one.
    func perspectiveRotation(
        _ angle: Angle,
        axis: RotationAxis,
        anchor: UnitPoint = .center,
        perspective: CGFloat = 0.5
    ) -> some View {
        #if os(visionOS)
        rotation3DEffect(angle, axis: (x: axis.x, y: axis.y, z: axis.depth))
        #else
        rotation3DEffect(angle, axis: (x: axis.x, y: axis.y, z: axis.depth), anchor: anchor, perspective: perspective)
        #endif
    }
}

// MARK: - Glass effect container
/// Groups Liquid Glass shapes so they blend and morph together. visionOS has
/// no `GlassEffectContainer` (its windows are already glass), so there the
/// content renders as a plain group.
struct GlassContainer<Content: View>: View {
    let spacing: CGFloat?
    let content: Content

    init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        #if os(visionOS)
        content
        #else
        GlassEffectContainer(spacing: spacing) { content }
        #endif
    }
}

// MARK: - Toolbar placement
extension ToolbarItemPlacement {
    /// A trailing action placement: the navigation bar's trailing edge on iOS
    /// and visionOS, the window toolbar on macOS.
    static var trailingAction: ToolbarItemPlacement {
        #if !os(macOS)
        .topBarTrailing
        #else
        .automatic
        #endif
    }

    /// The bar above the software keyboard. visionOS has no keyboard toolbar,
    /// so there the items sit in the window's bottom ornament.
    static var keyboardAccessory: ToolbarItemPlacement {
        #if os(visionOS)
        .bottomOrnament
        #else
        .keyboard
        #endif
    }
}

// MARK: - Platform
enum Platform {
    /// True on native macOS. Use to branch UI that must differ at runtime —
    /// e.g. always showing a primary footer button, since macOS has no software
    /// keyboard to dismiss and `.keyboard` toolbars don't render there.
    static var isMac: Bool {
        #if os(macOS)
        true
        #else
        false
        #endif
    }

    /// Copies a string to the system clipboard (UIPasteboard on iOS,
    /// NSPasteboard on macOS).
    static func copyToClipboard(_ string: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = string
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(string, forType: .string)
        #endif
    }

    /// The user's device name — `UIDevice` on iOS, the host name on macOS.
    static var deviceDisplayName: String {
        #if canImport(UIKit)
        UIDevice.current.name
        #elseif canImport(AppKit)
        Host.current().localizedName ?? "Mac"
        #else
        "Device"
        #endif
    }
}
