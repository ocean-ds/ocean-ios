//
//  OceanSwiftUI+Tag.swift
//  OceanComponents
//
//  Created by Vinicius Romeiro on 24/11/23.
//

import SwiftUI
import OceanTokens

extension OceanSwiftUI {
    // MARK: Parameters

    public class TagParameters: ObservableObject {
        @Published public var label: String
        @Published public var hasLabelBold: Bool
        @Published public var icon: UIImage?
        @Published public var status: Status
        @Published public var appearance: Appearance
        @Published public var size: Size
        @Published public var showSkeleton: Bool
        @Published public var font: UIFont?

        /// Set by the Transaction List amount block: the pill may shrink and the label truncates on one
        /// line with a tail ellipsis (full label kept for VoiceOver). Other callers keep the pill at the
        /// label's full width.
        var truncatesLabel = false

        public enum Status {
            case positive
            case warning
            case negative
            case complementary
            case neutralInterface
            case neutralPrimary
            case highlightImportant
            case highlightNeutral
            case highlightComplementary
        }

        /// `translucent` is the tag over a colored header (Figma MR-937): the status background at 24%
        /// opacity with a light label, mirroring `OceanTagAppearance.Translucent` on Android.
        public enum Appearance {
            case `default`
            case translucent
        }

        public enum Size {
            case medium
            case small
            case corner
        }

        public init(label: String = "",
                    hasLabelBold: Bool = false,
                    icon: UIImage? = nil,
                    status: Status = .positive,
                    appearance: Appearance = .default,
                    size: Size = .medium,
                    showSkeleton: Bool = false,
                    font: UIFont? = nil) {
            self.label = label
            self.hasLabelBold = hasLabelBold
            self.icon = icon
            self.status = status
            self.appearance = appearance
            self.size = size
            self.showSkeleton = showSkeleton
            self.font = font
        }
    }

    public struct Tag: View {

        // MARK: Properties for UIKit

        public lazy var hostingController = UIHostingController(rootView: self)
        public lazy var uiView = self.hostingController.getUIView()

        // MARK: Builder

        public typealias Builder = (Tag) -> Void

        // MARK: Properties

        @ObservedObject public var parameters: TagParameters

        // MARK: Properties private

        // MARK: Constructors

        public init(parameters: TagParameters = TagParameters()) {
            self.parameters = parameters
        }

        public init(builder: Builder) {
            self.init()
            builder(self)
        }

        // MARK: View SwiftUI

        public var body: some View {
            if parameters.size == .corner {
                cornerBody
            } else {
                defaultBody
            }
        }

        private var defaultBody: some View {
            HStack {
                HStack {
                    if let icon = self.parameters.icon {
                        Image(uiImage: icon)
                            .resizable()
                            .renderingMode(.template)
                            .frame(width: 16, height: 16, alignment: .center)
                            .foregroundColor(Color(self.getColor()))

                        Spacer().frame(width: Ocean.size.spacingStackXxxs)
                    }

                    if let font = resolvedLabelFont() {
                        Text(parameters.label)
                            .font(Font(font))
                            .foregroundColor(Color(getColor()))
                            .lineLimit(1)
                    } else {
                        OceanSwiftUI.Typography.captionBold { label in
                            label.parameters.text = self.parameters.label
                            label.parameters.textColor = self.getColor()
                            label.parameters.lineLimit = 1
                        }
                    }
                }
                .fixedSize(horizontal: !parameters.truncatesLabel, vertical: false)
                .padding(.leading, leadingPadding)
                .padding(.trailing, self.parameters.size == .medium ? Ocean.size.spacingStackXxs : Ocean.size.spacingStackXxxs)
                .frame(height: pillHeight)
            }
            .background(Color(self.getBackgroundColor()))
            .cornerRadius(Ocean.size.borderRadiusLg)
            .modifier(TagFullLabelAccessibility(label: parameters.label, isActive: parameters.truncatesLabel))
            .oceanSkeleton(isActive: self.parameters.showSkeleton)
        }

        private var cornerBody: some View {
            let resolvedFont: UIFont = parameters.font
                ?? UIFont.baseExtraBold(size: Ocean.font.fontSizeXxxxs)
                ?? .systemFont(ofSize: Ocean.font.fontSizeXxxxs, weight: .heavy)

            return Text(parameters.label)
                .font(Font(resolvedFont))
                .foregroundColor(Color(getColor()))
                .padding(.horizontal, Ocean.size.spacingStackXxs)
                .padding(.vertical, Ocean.size.spacingStackXxxs)
                .background(Color(getBackgroundColor()))
                .cornerRadius(Ocean.size.borderRadiusSm, corners: [.bottomLeft])
                .accessibility(label: Text(parameters.label))
                .oceanSkeleton(isActive: parameters.showSkeleton)
        }

        // MARK: Methods private

        /// Figma `Tag / Default` (3594:34230): Medium = 20 (4 + 12 + 4, or 2 + 16pt icon + 2),
        /// Small = 16 (4 + 10pt label at 0.8 line height + 4). The label is centered in the pill.
        var pillHeight: CGFloat {
            parameters.size == .small
                ? Ocean.size.spacingStackXxxs * 2 + Ocean.size.spacingStackXxs
                : Ocean.size.spacingStackXxxs * 2 + Ocean.font.fontSizeXxxs
        }

        /// Medium with icon starts 6pt from the edge (Figma `pl-6`); otherwise the horizontal padding.
        var leadingPadding: CGFloat {
            switch parameters.size {
            case .medium where parameters.icon != nil:
                return Ocean.size.spacingStackXxxs + Ocean.size.spacingStackXxxs / 2
            case .medium, .corner:
                return Ocean.size.spacingStackXxs
            case .small:
                return Ocean.size.spacingStackXxxs
            }
        }

        func resolvedLabelFont() -> UIFont? {
            if let font = parameters.font {
                return font
            }

            switch parameters.size {
            case .small where isHighlight:
                return .baseExtraBold(size: Ocean.font.fontSizeXxxxs) ?? .systemFont(ofSize: Ocean.font.fontSizeXxxxs, weight: .heavy)
            case .small:
                return .baseBold(size: Ocean.font.fontSizeXxxxs) ?? .systemFont(ofSize: Ocean.font.fontSizeXxxxs, weight: .bold)
            case .medium where isHighlight:
                return .baseExtraBold(size: Ocean.font.fontSizeXxxs)
                    ?? .systemFont(ofSize: Ocean.font.fontSizeXxxs, weight: .heavy)
            case .medium, .corner:
                return nil
            }
        }

        var isHighlight: Bool {
            switch parameters.status {
            case .highlightImportant, .highlightNeutral, .highlightComplementary:
                return true
            default:
                return false
            }
        }

        static let translucentAlpha = Ocean.size.opacityLevelSoft

        func getColor() -> UIColor {
            if parameters.appearance == .translucent, let color = translucentColor() {
                return color
            }

            switch parameters.status {
            case .positive:
                return Ocean.color.colorStatusPositiveDeep
            case .warning:
                return Ocean.color.colorStatusWarningDeep
            case .negative:
                return Ocean.color.colorStatusNegativePure
            case .complementary:
                return Ocean.color.colorComplementaryDeep
            case .neutralInterface:
                return Ocean.color.colorInterfaceDarkUp
            case .neutralPrimary:
                return Ocean.color.colorBrandPrimaryDown
            case .highlightImportant, .highlightNeutral, .highlightComplementary:
                return Ocean.color.colorInterfaceLightPure
            }
        }

        func getBackgroundColor() -> UIColor {
            if parameters.appearance == .translucent, let color = translucentBackgroundColor() {
                return color.withAlphaComponent(Self.translucentAlpha)
            }

            switch parameters.status {
            case .positive:
                return Ocean.color.colorStatusPositiveUp
            case .warning:
                return Ocean.color.colorStatusWarningUp
            case .negative:
                return Ocean.color.colorStatusNegativeUp
            case .complementary:
                return Ocean.color.colorComplementaryPure.withAlphaComponent(Ocean.size.opacityLevelSemitransparent)
            case .neutralInterface:
                return Ocean.color.colorInterfaceLightUp
            case .neutralPrimary:
                return Ocean.color.colorInterfaceLightUp
            case .highlightImportant:
                return Ocean.color.colorHighlightPure
            case .highlightNeutral:
                return Ocean.color.colorBrandPrimaryDown
            case .highlightComplementary:
                return Ocean.color.colorComplementaryPure
            }
        }

        private func translucentColor() -> UIColor? {
            switch parameters.status {
            case .positive, .warning, .negative, .complementary, .neutralInterface:
                return Ocean.color.colorInterfaceLightPure
            case .neutralPrimary:
                return Ocean.color.colorInterfaceDarkDeep
            case .highlightImportant, .highlightNeutral, .highlightComplementary:
                return nil
            }
        }

        private func translucentBackgroundColor() -> UIColor? {
            switch parameters.status {
            case .positive:
                return Ocean.color.colorStatusPositiveDown
            case .warning:
                return Ocean.color.colorStatusWarningDown
            case .negative:
                return Ocean.color.colorStatusNegativeDown
            case .complementary:
                return Ocean.color.colorComplementaryDown
            case .neutralInterface:
                return Ocean.color.colorInterfaceDarkUp
            case .neutralPrimary:
                return Ocean.color.colorBrandPrimaryUp
            case .highlightImportant, .highlightNeutral, .highlightComplementary:
                return nil
            }
        }
    }
}

/// A truncated tag still reads its full label to VoiceOver.
private struct TagFullLabelAccessibility: ViewModifier {
    let label: String
    let isActive: Bool

    func body(content: Content) -> some View {
        if isActive {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(label))
        } else {
            content
        }
    }
}
