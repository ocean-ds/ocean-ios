//
//  TransactionListFamilyTests.swift
//  OceanDesignSystemTests
//
//  Copyright © 2026 Blu Pagamentos. All rights reserved.
//

import XCTest
import SwiftUI
import Combine
import OceanTokens
@testable import OceanComponents

/// Transaction List family (MR-615): shared Content List / Amount Details blocks, the rows and the
/// expandable with the Figma structure. Layout assertions measure the rendered height, the same way
/// `TransactionFooterSpacingTests` does.
final class TransactionListFamilyTests: XCTestCase {

    private typealias ContentType = OceanSwiftUI.ContentListParameters.ContentListItemType

    private let width: CGFloat = 360

    override func setUp() {
        super.setUp()
        Ocean.installFonts()
    }

    // MARK: - Helpers

    private func measuredHeight<V: View>(_ view: V) -> CGFloat {
        let controller = UIHostingController(rootView: view.frame(width: width))
        controller.view.frame = CGRect(x: 0, y: 0, width: width, height: 2000)
        controller.view.layoutIfNeeded()
        return controller.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)).height
    }

    private func content(_ size: OceanSwiftUI.ContentListParameters.Size = .md,
                         type: ContentType = .default) -> OceanSwiftUI.ContentListParameters {
        .init(title: "Title", description: "Description", caption: "Caption", type: type, size: size)
    }

    private func amount(_ size: OceanSwiftUI.AmountDetailsParameters.Size = .md,
                        type: OceanSwiftUI.AmountDetailsParameters.AmountType = .default) -> OceanSwiftUI.AmountDetailsParameters {
        .init(amount: "R$ 10,00",
              strikethroughAmount: "R$ 12,00",
              type: type,
              size: size,
              tag: .init(label: "Label", status: .positive),
              additionalData: "Additional data")
    }

    private func contentList(_ parameters: OceanSwiftUI.ContentListParameters) -> OceanSwiftUI.ContentList {
        OceanSwiftUI.ContentList(parameters: parameters)
    }

    // MARK: - Content List (shared block)

    func testContentListDefaultsKeepTheCurrentRendering() {
        let parameters = OceanSwiftUI.ContentListParameters(title: "Title", description: "Description")

        XCTAssertEqual(parameters.size, .md)
        XCTAssertEqual(parameters.strikethroughText, "")
        XCTAssertEqual(parameters.renderingStyle, .legacy)
        XCTAssertEqual(parameters.resolved().renderingStyle, .legacy)
        parameters.renderingStyle = .transactionListFamily
        XCTAssertEqual(parameters.resolved().renderingStyle, .transactionListFamily)
        parameters.renderingStyle = .legacy
        for type in [ContentType.default, .inactive, .highlight, .highlightLead] {
            parameters.type = type
            XCTAssertFalse(parameters.appliesFigmaMetrics, "existing type \(type) must keep the legacy rendering in md")
        }
    }

    func testNewTypesSmallSizeAndTheFamilyUseTheFigmaMetrics() {
        for type in [ContentType.positive, .warning, .strikethrough] {
            XCTAssertTrue(content(type: type).appliesFigmaMetrics)
        }
        XCTAssertTrue(content(.sm).appliesFigmaMetrics)
        XCTAssertTrue(content().resolved(renderingStyle: .transactionListFamily).appliesFigmaMetrics)
    }

    func testSmallSizeUsesTheChildTypography() {
        let small = contentList(content(.sm))
        let medium = contentList(content().resolved(renderingStyle: .transactionListFamily))

        XCTAssertEqual(small.figmaTitleFont?.pointSize, Ocean.font.fontSizeXxxs)
        XCTAssertEqual(small.figmaTitleFont?.fontName, UIFont.baseSemiBold(size: 12)?.fontName)
        XCTAssertEqual(small.figmaDescriptionFont?.pointSize, Ocean.font.fontSizeXxs)
        XCTAssertEqual(medium.figmaTitleFont?.pointSize, Ocean.font.fontSizeXxs)
        XCTAssertEqual(medium.figmaDescriptionFont?.pointSize, Ocean.font.fontSizeXs)
    }

    func testContentTypesUseTheFigmaColors() {
        XCTAssertEqual(contentList(content(type: .positive)).figmaDescriptionColor, Ocean.color.colorStatusPositiveDeep)
        XCTAssertEqual(contentList(content(type: .warning)).figmaDescriptionColor, Ocean.color.colorStatusWarningDeep)
        XCTAssertEqual(contentList(content(type: .strikethrough)).figmaDescriptionColor, Ocean.color.colorStatusPositiveDeep)
        XCTAssertEqual(contentList(content(.sm, type: .inactive)).figmaDescriptionColor, Ocean.color.colorInterfaceDarkUp)
        XCTAssertEqual(contentList(content(.sm, type: .inactive)).figmaTitleColor, Ocean.color.colorInterfaceDarkUp)
        XCTAssertEqual(contentList(content(.sm)).figmaDescriptionColor, Ocean.color.colorInterfaceDarkDeep)
        XCTAssertEqual(contentList(content(.sm)).figmaTitleColor, Ocean.color.colorInterfaceDarkDown)
    }

    func testSmallContentIsShorterThanMedium() {
        let medium = measuredHeight(contentList(content(type: .positive).resolved(padding: .all(0))))
        let small = measuredHeight(contentList(content(.sm, type: .positive).resolved(padding: .all(0))))

        XCTAssertLessThan(small, medium)
    }

    func testStrikethroughTextIsDrawnOnTheDescriptionLine() {
        let withoutStrike = content(type: .strikethrough).resolved(padding: .all(0))
        let withStrike = content(type: .strikethrough).resolved(padding: .all(0))
        withStrike.strikethroughText = "Strikethrough"

        XCTAssertEqual(measuredHeight(contentList(withStrike)), measuredHeight(contentList(withoutStrike)), accuracy: 0.5,
                       "the struck text sits beside the description, not on a new line")
    }

    func testResolvedCopyKeepsTheContent() {
        let source = content(.sm, type: .strikethrough)
        source.strikethroughText = "R$ 1,00"
        source.tagTitle = "Tag"

        let copy = source.resolved(type: .inactive, padding: .all(0))

        XCTAssertEqual(copy.title, source.title)
        XCTAssertEqual(copy.description, source.description)
        XCTAssertEqual(copy.caption, source.caption)
        XCTAssertEqual(copy.tagTitle, source.tagTitle)
        XCTAssertEqual(copy.size, .sm)
        XCTAssertEqual(copy.strikethroughText, "R$ 1,00")
        XCTAssertEqual(copy.type, .inactive)
        XCTAssertEqual(copy.padding, .all(0))
    }

    func testNewTypesAreAvailableFromTokens() {
        XCTAssertEqual("positive".toOceanContentType(), .positive)
        XCTAssertEqual("warning".toOceanContentType(), .warning)
        XCTAssertEqual("strikethrough".toOceanContentType(), .strikethrough)
    }

    func testInactiveWinsOverACustomDescriptionColorInTheFigmaMetrics() {
        let parameters = content(.sm, type: .inactive)
        parameters.descriptionColor = Ocean.color.colorStatusNegativePure

        XCTAssertEqual(contentList(parameters).figmaDescriptionColor, Ocean.color.colorInterfaceDarkUp)
    }

    // MARK: - Amount Details (shared block)

    func testNegativeAmountIsPrefixed() {
        XCTAssertEqual(amount(type: .negative).displayAmount, "- R$ 10,00")
        XCTAssertEqual(amount(type: .positive).displayAmount, "R$ 10,00")
    }

    func testAmountColorsFollowTheType() {
        XCTAssertEqual(amount(type: .default).amountColor, Ocean.color.colorInterfaceDarkDeep)
        XCTAssertEqual(amount(type: .negative).amountColor, Ocean.color.colorInterfaceDarkDeep)
        XCTAssertEqual(amount(type: .positive).amountColor, Ocean.color.colorStatusPositiveDeep)
        XCTAssertEqual(amount(type: .strikethrough).amountColor, Ocean.color.colorStatusPositiveDeep)
        XCTAssertEqual(amount(type: .strikethroughNeutral).amountColor, Ocean.color.colorInterfaceDarkDeep)
        XCTAssertEqual(amount(type: .inactive).amountColor, Ocean.color.colorInterfaceDarkUp)
        XCTAssertEqual(amount(type: .inactive).additionalDataColor, Ocean.color.colorInterfaceDarkUp)
    }

    func testStrikethroughIsShownOnlyForTheStrikethroughTypes() {
        XCTAssertTrue(amount(type: .strikethrough).showsStrikethrough)
        XCTAssertTrue(amount(type: .strikethroughNeutral).showsStrikethrough)
        XCTAssertFalse(amount(type: .default).showsStrikethrough)
        XCTAssertFalse(OceanSwiftUI.AmountDetailsParameters(amount: "Grátis", type: .strikethrough).showsStrikethrough)
    }

    func testTagSizeFollowsTheAmountSizeAndTurnsNeutralWhenInactive() {
        XCTAssertEqual(amount(.md).resolvedTag?.size, .medium)
        XCTAssertEqual(amount(.sm).resolvedTag?.size, .small)
        XCTAssertEqual(amount(type: .positive).resolvedTag?.status, .positive)
        XCTAssertEqual(amount(type: .inactive).resolvedTag?.status, .neutralInterface)
        XCTAssertNil(OceanSwiftUI.AmountDetailsParameters(amount: "R$ 1,00", tag: .init(label: "")).resolvedTag)
    }

    func testAmountFontSizes() {
        XCTAssertEqual(amount(.md).fontSize, Ocean.font.fontSizeXs)
        XCTAssertEqual(amount(.sm).fontSize, Ocean.font.fontSizeXxs)
        XCTAssertLessThan(measuredHeight(OceanSwiftUI.AmountDetails(parameters: amount(.sm))),
                          measuredHeight(OceanSwiftUI.AmountDetails(parameters: amount(.md))))
    }

    func testTagEditsRefreshTheAmount() {
        let parameters = amount()
        var notifications = 0
        let subscription = parameters.objectWillChange.sink { notifications += 1 }

        parameters.tag?.label = "Novo"

        XCTAssertEqual(notifications, 1)
        XCTAssertEqual(parameters.resolvedTag?.label, "Novo")
        subscription.cancel()
    }

    // MARK: - Rows

    func testDisabledRowUsesTheInactiveTypes() {
        let parameters = OceanSwiftUI.TransactionListReadOnlyParameters(state: .disabled,
                                                                        contentList: content(type: .positive),
                                                                        amountDetails: amount(type: .positive))

        XCTAssertEqual(parameters.resolvedContentList().type, .inactive)
        XCTAssertEqual(parameters.resolvedAmountDetails().type, .inactive)
        XCTAssertEqual(parameters.resolvedAmountDetails().resolvedTag?.status, .neutralInterface)
        XCTAssertFalse(parameters.isEnabled)
    }

    func testDefaultRowKeepsItsTypesAndUsesTheFamilyMetrics() {
        let parameters = OceanSwiftUI.TransactionListReadOnlyParameters(contentList: content(type: .warning),
                                                                        amountDetails: amount(type: .negative))

        XCTAssertEqual(parameters.resolvedContentList().type, .warning)
        XCTAssertEqual(parameters.resolvedContentList().renderingStyle, .transactionListFamily)
        XCTAssertEqual(parameters.resolvedContentList().padding, .all(0))
        XCTAssertEqual(parameters.resolvedAmountDetails().type, .negative)
        XCTAssertTrue(parameters.isEnabled)
        XCTAssertFalse(OceanSwiftUI.TransactionListReadOnlyParameters(state: .loading).isEnabled)
    }

    func testTransactionFooterRowUsesSmallEmphasizedContentAndAmount() {
        let row = OceanSwiftUI.TransactionFooterRow(
            contentList: .init(title: "Taxa"),
            amountDetails: .init(amount: "Grátis")
        )
        let resolvedContentList = OceanSwiftUI.TransactionListReadOnlyParameters(
            contentList: row.contentList,
            amountDetails: row.amountDetails
        ).resolvedContentList()
        let content = contentList(resolvedContentList)

        XCTAssertEqual(row.contentList.size, .sm)
        XCTAssertEqual(row.contentList.renderingStyle, .transactionSummaryRow)
        XCTAssertEqual(resolvedContentList.renderingStyle, .transactionSummaryRow)
        XCTAssertEqual(row.amountDetails.size, .sm)
        XCTAssertEqual(content.figmaTitleFont?.pointSize, Ocean.font.fontSizeXxs)
        XCTAssertEqual(content.figmaTitleFont?.fontName, UIFont.baseRegular(size: Ocean.font.fontSizeXxs)?.fontName)
        XCTAssertEqual(content.figmaTitleColor, Ocean.color.colorInterfaceDarkDeep)

        row.contentList.type = .inactive
        let inactiveContentList = OceanSwiftUI.TransactionListReadOnlyParameters(
            contentList: row.contentList,
            amountDetails: row.amountDetails
        ).resolvedContentList()
        let inactiveContent = contentList(inactiveContentList)
        XCTAssertEqual(inactiveContent.figmaTitleColor, Ocean.color.colorInterfaceDarkUp)
    }

    func testContentAndAmountSizesAreIndependent() {
        let mixed = OceanSwiftUI.TransactionListReadOnlyParameters(contentList: content(.sm), amountDetails: amount(.md))

        XCTAssertEqual(mixed.resolvedContentList().size, .sm)
        XCTAssertEqual(mixed.resolvedAmountDetails().size, .md)

        func row(_ contentSize: OceanSwiftUI.ContentListParameters.Size,
                 _ amountSize: OceanSwiftUI.AmountDetailsParameters.Size) -> CGFloat {
            measuredHeight(OceanSwiftUI.TransactionListReadOnly(parameters: .init(contentList: content(contentSize),
                                                                                  amountDetails: amount(amountSize),
                                                                                  showDivider: false)))
        }

        XCTAssertLessThan(row(.sm, .sm), row(.md, .md))
        XCTAssertLessThan(row(.sm, .sm), row(.sm, .md), "a bigger amount grows the row while the content stays small")
    }

    func testDividerAddsOnePoint() {
        let withDivider = measuredHeight(OceanSwiftUI.TransactionListReadOnly(parameters: .init(contentList: content(),
                                                                                                amountDetails: amount())))
        let withoutDivider = measuredHeight(OceanSwiftUI.TransactionListReadOnly(parameters: .init(contentList: content(),
                                                                                                   amountDetails: amount(),
                                                                                                   showDivider: false)))

        XCTAssertEqual(withDivider - withoutDivider, 1, accuracy: 0.5)
    }

    func testRowPaddingIsSpacingStackXs() {
        let row = measuredHeight(OceanSwiftUI.TransactionListReadOnly(parameters: .init(contentList: content(),
                                                                                        amountDetails: amount(),
                                                                                        showDivider: false)))
        let block = measuredHeight(HStack(spacing: Ocean.size.spacingStackXxs) {
            OceanSwiftUI.ContentList(
                parameters: content().resolved(padding: .all(0), renderingStyle: .transactionListFamily)
            )
            OceanSwiftUI.AmountDetails(parameters: amount())
        })

        XCTAssertEqual(row - block, Ocean.size.spacingStackXs * 2, accuracy: 0.5)
    }

    func testNestedChangesRefreshTheRow() {
        let parameters = OceanSwiftUI.TransactionListActionParameters(contentList: content(), amountDetails: amount())
        var notifications = 0
        let subscription = parameters.objectWillChange.sink { notifications += 1 }

        parameters.contentList.title = "Other"
        parameters.amountDetails.amount = "R$ 1,00"
        parameters.contentList = content()
        parameters.contentList.description = "Observed after replacing the block"

        XCTAssertGreaterThanOrEqual(notifications, 4)
        subscription.cancel()
    }

    func testActionKeepsItsCallback() {
        var touches = 0
        let parameters = OceanSwiftUI.TransactionListActionParameters(onTouch: { touches += 1 })

        parameters.onTouch()

        XCTAssertEqual(touches, 1)
        XCTAssertTrue(parameters.showDivider)
    }

    func testIconColorsAreClosedTokens() {
        typealias IconColor = OceanSwiftUI.TransactionListIconColor

        XCTAssertEqual(IconColor.default.color, Ocean.color.colorInterfaceDarkUp)
        XCTAssertEqual(IconColor.onColor.color, Ocean.color.colorInterfaceDarkDown)
        XCTAssertEqual(IconColor.highlight.color, Ocean.color.colorBrandPrimaryDown)
        XCTAssertEqual(OceanSwiftUI.TransactionListReadOnlyParameters().iconColor, .default)
    }

    func testChildIconDefaultsToLightDownAndAnExplicitColorOverridesIt() {
        let child = OceanSwiftUI.TransactionListChildActionParameters()
        XCTAssertEqual(child.resolvedIconColor, Ocean.color.colorInterfaceLightDown)

        for iconColor in [OceanSwiftUI.TransactionListIconColor.default, .onColor, .highlight] {
            XCTAssertEqual(OceanSwiftUI.TransactionListChildReadOnlyParameters(iconColor: iconColor).resolvedIconColor, iconColor.color)
        }

        XCTAssertEqual(OceanSwiftUI.TransactionListChildReadOnlyParameters(state: .disabled).resolvedIconColor,
                       Ocean.color.colorInterfaceLightDeep)
        XCTAssertEqual(OceanSwiftUI.TransactionListReadOnlyParameters().resolvedIconColor, Ocean.color.colorInterfaceDarkUp)
    }

    func testDisabledForcesTheIconToLightDeep() {
        for iconColor in [OceanSwiftUI.TransactionListIconColor.default, .onColor, .highlight] {
            let row = OceanSwiftUI.TransactionListActionParameters(state: .disabled, iconColor: iconColor)
            let child = OceanSwiftUI.TransactionListChildReadOnlyParameters(state: .disabled, iconColor: iconColor)

            XCTAssertEqual(row.resolvedIconColor, Ocean.color.colorInterfaceLightDeep)
            XCTAssertEqual(child.resolvedIconColor, Ocean.color.colorInterfaceLightDeep)
            XCTAssertEqual(OceanSwiftUI.TransactionListParameters(iconColor: iconColor).resolvedIconColor, iconColor.color)
        }
    }

    @MainActor
    func testRowsAreTransparentToSitOnColoredBackgrounds() throws {
        guard #available(iOS 16.0, *) else { throw XCTSkip("ImageRenderer requires iOS 16") }

        let renderer = ImageRenderer(content: OceanSwiftUI.TransactionListReadOnly(parameters: .init(iconColor: .onColor,
                                                                                                    showDivider: false))
            .frame(width: width, height: 80)
            .background(Color(Ocean.color.colorStatusWarningUp)))
        let image = try XCTUnwrap(renderer.uiImage?.cgImage)
        let corner = try XCTUnwrap(image.cropping(to: CGRect(x: image.width - 2, y: 2, width: 1, height: 1)))

        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIImage(cgImage: corner).pixelColor().getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        var expectedRed: CGFloat = 0, expectedGreen: CGFloat = 0, expectedBlue: CGFloat = 0, expectedAlpha: CGFloat = 0
        Ocean.color.colorStatusWarningUp.getRed(&expectedRed, green: &expectedGreen, blue: &expectedBlue, alpha: &expectedAlpha)

        XCTAssertEqual(red, expectedRed, accuracy: 0.03)
        XCTAssertEqual(green, expectedGreen, accuracy: 0.03)
        XCTAssertEqual(blue, expectedBlue, accuracy: 0.03, "the row must not paint white over the hero background")
    }

    func testDensityPaddingTokens() {
        let defaultRow = OceanSwiftUI.TransactionListReadOnlyParameters()
        let compactRow = OceanSwiftUI.TransactionListReadOnlyParameters(density: .compact)

        XCTAssertEqual(defaultRow.density, .default)
        XCTAssertEqual(defaultRow.rowVerticalPadding, Ocean.size.spacingStackXs)
        XCTAssertEqual(compactRow.rowVerticalPadding, Ocean.size.spacingStackXxs)
        XCTAssertEqual(OceanSwiftUI.TransactionListChildActionParameters().childVerticalPadding, Ocean.size.spacingStackXxsExtra)
        XCTAssertEqual(OceanSwiftUI.TransactionListChildReadOnlyParameters(density: .compact).childVerticalPadding,
                       Ocean.size.spacingStackXxs)
    }

    func testCompactRowsAreShorterByTheirPaddingDifference() {
        func row(_ density: OceanSwiftUI.TransactionListDensity, state: OceanSwiftUI.TransactionListState = .default) -> CGFloat {
            measuredHeight(OceanSwiftUI.TransactionListAction(parameters: .init(state: state,
                                                                                contentList: content(),
                                                                                amountDetails: amount(),
                                                                                showDivider: false,
                                                                                density: density)))
        }
        func selectable(_ density: OceanSwiftUI.TransactionListDensity) -> CGFloat {
            measuredHeight(OceanSwiftUI.TransactionListSelectable(parameters: .init(contentList: content(),
                                                                                    amountDetails: amount(),
                                                                                    showDivider: false,
                                                                                    density: density)))
        }
        func child(_ density: OceanSwiftUI.TransactionListDensity) -> CGFloat {
            measuredHeight(OceanSwiftUI.TransactionListChildReadOnly(parameters: .init(contentList: content(.sm),
                                                                                       amountDetails: amount(.sm),
                                                                                       density: density)))
        }

        let topLevelDelta = (Ocean.size.spacingStackXs - Ocean.size.spacingStackXxs) * 2
        XCTAssertEqual(row(.default) - row(.compact), topLevelDelta, accuracy: 0.5)
        XCTAssertEqual(row(.default, state: .loading) - row(.compact, state: .loading), topLevelDelta, accuracy: 0.5,
                       "the skeleton follows the density")
        XCTAssertEqual(selectable(.default) - selectable(.compact), topLevelDelta, accuracy: 0.5)
        XCTAssertEqual(child(.default) - child(.compact), (Ocean.size.spacingStackXxsExtra - Ocean.size.spacingStackXxs) * 2,
                       accuracy: 0.5)
    }

    func testCompactExpandableHeaderIsShorter() {
        func expandable(_ density: OceanSwiftUI.TransactionListDensity) -> CGFloat {
            measuredHeight(OceanSwiftUI.TransactionListExpandable(parameters: .init(hasDivider: false,
                                                                                    header: .init(contentList: content(),
                                                                                                  amountDetails: amount(),
                                                                                                  density: density))))
        }

        XCTAssertEqual(expandable(.default) - expandable(.compact),
                       (Ocean.size.spacingStackXs - Ocean.size.spacingStackXxs) * 2, accuracy: 0.5)
    }

    // MARK: - Figma heights (Read Only 26559:4449, density 26804:18127)

    private func readOnlyHeight(_ contentSize: OceanSwiftUI.ContentListParameters.Size,
                                _ amountSize: OceanSwiftUI.AmountDetailsParameters.Size,
                                density: OceanSwiftUI.TransactionListDensity = .default,
                                state: OceanSwiftUI.TransactionListState = .default) -> CGFloat {
        let amount = OceanSwiftUI.AmountDetailsParameters(amount: "R$ 0,00",
                                                          size: amountSize,
                                                          tag: .init(label: "Label", status: .positive),
                                                          additionalData: "Additional data")
        return measuredHeight(OceanSwiftUI.TransactionListReadOnly(parameters: .init(state: state,
                                                                                     icon: Ocean.icon.placeholderOutline,
                                                                                     contentList: content(contentSize),
                                                                                     amountDetails: amount,
                                                                                     density: density)))
    }

    func testReadOnlyHeightsMatchFigma() {
        XCTAssertEqual(readOnlyHeight(.md, .md), 100, accuracy: 0.5, "Figma State=Default/Disabled (md)")
        XCTAssertEqual(readOnlyHeight(.md, .md, state: .disabled), 100, accuracy: 0.5)
        XCTAssertEqual(readOnlyHeight(.sm, .sm), 94, accuracy: 0.5, "Figma density Default (sm)")
        XCTAssertEqual(readOnlyHeight(.sm, .sm, density: .compact), 78, accuracy: 0.5, "Figma density Compact (sm)")
        XCTAssertEqual(readOnlyHeight(.md, .md, state: .loading), 73, accuracy: 0.5, "Figma State=Loading")
    }

    func testLoadingReservesTheIconOnlyWhenTheRowHasOne() {
        func leadingWidth(_ icon: UIImage?, _ state: OceanSwiftUI.TransactionListState) -> CGFloat {
            let leading = TransactionListLeadingIcon(parameters: .init(state: state, icon: icon))
            let row = HStack(spacing: 0) {
                leading
                Color.clear.frame(width: 1, height: 1)
            }
            return UIHostingController(rootView: row.fixedSize()).sizeThatFits(in: CGSize(width: width, height: 100)).width - 1
        }

        XCTAssertEqual(leadingWidth(nil, .loading), 0, accuracy: 0.5, "no icon, no square in the skeleton")
        XCTAssertEqual(leadingWidth(nil, .default), 0, accuracy: 0.5)
        XCTAssertEqual(leadingWidth(Ocean.icon.placeholderOutline, .loading), TransactionListLeadingIcon.side, accuracy: 0.5)
        XCTAssertEqual(leadingWidth(Ocean.icon.placeholderOutline, .default), TransactionListLeadingIcon.side, accuracy: 0.5)
    }

    func testBlocksUseTheFigmaLineHeight() {
        let amountMd = OceanSwiftUI.AmountDetailsParameters(amount: "R$ 0,00", size: .md,
                                                            tag: .init(label: "Label"), additionalData: "Additional data")
        let amountSm = OceanSwiftUI.AmountDetailsParameters(amount: "R$ 0,00", size: .sm,
                                                            tag: .init(label: "Label"), additionalData: "Additional data")

        // 24 value + 20 tag slot + 4 + 18 additional data / 21 + 16 + 4 + 18
        XCTAssertEqual(measuredHeight(OceanSwiftUI.AmountDetails(parameters: amountMd)), 66, accuracy: 0.5)
        XCTAssertEqual(measuredHeight(OceanSwiftUI.AmountDetails(parameters: amountSm)), 59, accuracy: 0.5)
        // 21 title + 24 description + 4 + 18 caption / 18 + 21 + 4 + 18
        XCTAssertEqual(
            measuredHeight(contentList(
                content().resolved(padding: .all(0), renderingStyle: .transactionListFamily)
            )),
            67,
            accuracy: 0.5
        )
        XCTAssertEqual(
            measuredHeight(contentList(
                content(.sm).resolved(padding: .all(0), renderingStyle: .transactionListFamily)
            )),
            61,
            accuracy: 0.5
        )
    }

    // MARK: - Tag (Figma Tag / Default 3594:34230)

    func testTagPillHeightsMatchFigma() {
        func tag(_ size: OceanSwiftUI.TagParameters.Size,
                 status: OceanSwiftUI.TagParameters.Status = .positive,
                 icon: UIImage? = nil) -> CGFloat {
            measuredHeight(OceanSwiftUI.Tag(parameters: .init(label: "Label", icon: icon, status: status, size: size)).fixedSize())
        }

        XCTAssertEqual(tag(.medium), 20, accuracy: 0.5)
        XCTAssertEqual(tag(.medium, icon: Ocean.icon.placeholderSolid), 20, accuracy: 0.5)
        XCTAssertEqual(tag(.medium, status: .highlightNeutral), 20, accuracy: 0.5)
        XCTAssertEqual(tag(.small), 16, accuracy: 0.5)
        XCTAssertEqual(tag(.small, status: .highlightImportant), 16, accuracy: 0.5)
    }

    func testTagPaddingsFollowFigma() {
        XCTAssertEqual(OceanSwiftUI.Tag(parameters: .init(label: "L", size: .medium)).leadingPadding, 8)
        XCTAssertEqual(OceanSwiftUI.Tag(parameters: .init(label: "L", icon: Ocean.icon.placeholderSolid, size: .medium)).leadingPadding, 6)
        XCTAssertEqual(OceanSwiftUI.Tag(parameters: .init(label: "L", size: .small)).leadingPadding, 4)
    }

    // MARK: - Overflow (same rule as ocean-web #1275)

    private var longContent: OceanSwiftUI.ContentListParameters {
        .init(title: String(repeating: "Bank transfer ", count: 8),
              description: String(repeating: "Seashell Corporation Wholesale and Distribution Ltda ", count: 4),
              caption: String(repeating: "Order #7182, invoice 4821, scheduled for Oct 15 ", count: 4))
    }

    private var longAmount: OceanSwiftUI.AmountDetailsParameters {
        .init(amount: "R$ 1.314,28",
              tag: .init(label: "Payment scheduled for Oct 15 by bank transfer", status: .complementary),
              additionalData: String(repeating: "Transfer to Seashell Corporation, account 4821 ", count: 4))
    }

    func testContentTextsWrapUpToTwoLines() {
        let short = measuredHeight(contentList(
            content().resolved(padding: .all(0), renderingStyle: .transactionListFamily)
        ))
        let long = measuredHeight(contentList(
            longContent.resolved(padding: .all(0), renderingStyle: .transactionListFamily)
        ))

        XCTAssertEqual(transactionListTextLineLimit, 2)
        // Title (14), description (16) and caption (12) each get exactly one more line, never a third.
        XCTAssertEqual(long - short, secondLineHeight(14, 16, 12), accuracy: 1)
    }

    /// Height a second line adds to texts of these sizes (line height + Figma line spacing - first line slot).
    private func secondLineHeight(_ sizes: CGFloat...) -> CGFloat {
        sizes.reduce(0) { total, size in
            let font = UIFont.baseRegular(size: size)
            return total + 2 * (font?.lineHeight ?? 0) + figmaLineSpacing(font) - size * 1.5
        }
    }

    func testAdditionalDataWrapsUpToTwoLinesAndTheTagStaysOnOne() {
        let short = OceanSwiftUI.AmountDetailsParameters(amount: "R$ 1.314,28", tag: .init(label: "Label"),
                                                         additionalData: "Additional data")
        let shortHeight = measuredHeight(OceanSwiftUI.AmountDetails(parameters: short).frame(width: 120))
        let longHeight = measuredHeight(OceanSwiftUI.AmountDetails(parameters: longAmount).frame(width: 120))

        XCTAssertEqual(longHeight - shortHeight, secondLineHeight(12), accuracy: 1, "one extra additional data line, tag still 20")
    }

    func testAmountTagTruncatesAndKeepsItsLabel() {
        let tag = longAmount.resolvedTag

        XCTAssertEqual(tag?.truncatesLabel, true)
        XCTAssertEqual(tag?.label, "Payment scheduled for Oct 15 by bank transfer")
        XCTAssertFalse(OceanSwiftUI.TagParameters(label: "Label").truncatesLabel, "other tags keep their full width")
    }

    func testAmountTakesAtMostHalfOfTheRowButNeverLessThanItsValue() throws {
        guard #available(iOS 16.0, *) else { throw XCTSkip("Layout needs iOS 16") }
        typealias RowLayout = TransactionListContentLayout
        XCTAssertEqual(RowLayout.maxAmountShare, 0.5)
        XCTAssertEqual(RowLayout.amountWidth(rowWidth: 300, ideal: 80, minimum: 60), 80, "short amount keeps its width")
        XCTAssertEqual(RowLayout.amountWidth(rowWidth: 300, ideal: 400, minimum: 60), 150, "long amount capped at 50%")
        XCTAssertEqual(RowLayout.amountWidth(rowWidth: 100, ideal: 400, minimum: 80), 80, "the value never truncates")
    }

    func testLongRowKeepsTheRowWidthAndTheFigmaHeight() {
        let row = OceanSwiftUI.TransactionListReadOnly(parameters: .init(icon: Ocean.icon.placeholderOutline,
                                                                       contentList: longContent,
                                                                       amountDetails: longAmount,
                                                                       showDivider: false))
        let controller = UIHostingController(rootView: row.frame(width: width))
        let size = controller.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))

        XCTAssertEqual(size.width, width, accuracy: 0.5, "a long tag never widens the row")
        // 16 + (21 title + 24 description + 4 + 18 caption) + 16, plus one more line for each text
        XCTAssertEqual(size.height, 16 + 21 + 24 + 4 + 18 + 16 + secondLineHeight(14, 16, 12), accuracy: 1)
    }

    // MARK: - Selectable

    func testCheckboxTogglesAndIndeterminateBecomesSelected() {
        var selections: [Bool] = []
        let parameters = OceanSwiftUI.TransactionListSelectableParameters(isIndeterminate: true,
                                                                          hasError: true,
                                                                          onSelection: { selections.append($0) })

        parameters.toggleSelection()
        XCTAssertTrue(parameters.isSelected)
        XCTAssertFalse(parameters.isIndeterminate)
        XCTAssertFalse(parameters.hasError)

        parameters.toggleSelection()
        XCTAssertFalse(parameters.isSelected)
        XCTAssertEqual(selections, [true, false])
    }

    func testRadioOnlySelects() {
        let parameters = OceanSwiftUI.TransactionListSelectableParameters(controlType: .radio)

        parameters.toggleSelection()
        parameters.toggleSelection()

        XCTAssertTrue(parameters.isSelected)
    }

    func testSelectableDefaultsToTheAppVersion() {
        let parameters = OceanSwiftUI.TransactionListSelectableParameters()

        XCTAssertEqual(parameters.controlType, .checkbox)
        XCTAssertEqual(parameters.controlPosition, .trailing)
        XCTAssertNil(parameters.icon)
    }

    func testSelectableUsesSpacingStackXsBeforeTheControl() {
        func height(_ position: OceanSwiftUI.TransactionListSelectableParameters.ControlPosition) -> CGFloat {
            measuredHeight(OceanSwiftUI.TransactionListSelectable(parameters: .init(controlPosition: position,
                                                                                    contentList: content(),
                                                                                    amountDetails: amount())))
        }

        XCTAssertEqual(height(.trailing), height(.leading), accuracy: 0.5)
    }

    func testSelectionControlStates() {
        typealias Control = TransactionListSelectionControl

        func control(selected: Bool = false, indeterminate: Bool = false,
                     error: Bool = false, enabled: Bool = true) -> Control {
            Control(controlType: .checkbox, isSelected: selected, isIndeterminate: indeterminate,
                    hasError: error, isEnabled: enabled)
        }

        XCTAssertEqual(control().strokeColor, Ocean.color.colorInterfaceDarkUp)
        XCTAssertEqual(control().checkboxFillColor, Ocean.color.colorInterfaceLightPure)
        XCTAssertEqual(control(selected: true).checkboxFillColor, Ocean.color.colorComplementaryPure)
        XCTAssertEqual(control(indeterminate: true).checkboxFillColor, Ocean.color.colorComplementaryPure)
        XCTAssertEqual(control(error: true).strokeColor, Ocean.color.colorStatusNegativePure)
        XCTAssertEqual(control(enabled: false).strokeColor, Ocean.color.colorInterfaceLightDown)
        XCTAssertEqual(control(selected: true, enabled: false).checkboxFillColor, Ocean.color.colorInterfaceLightDeep)
        XCTAssertEqual(control(selected: true, enabled: false).strokeColor, Ocean.color.colorInterfaceLightDeep)
    }

    // MARK: - Action types

    func testActionDefaultsToChevron() {
        let parameters = OceanSwiftUI.TransactionListActionParameters()

        XCTAssertEqual(parameters.actionType, .chevron)
        XCTAssertFalse(parameters.isMenuActive)
    }

    func testMenuIconColors() {
        XCTAssertEqual(TransactionListMenuIcon(isActive: false, isDisabled: false).iconColor, Ocean.color.colorInterfaceDarkUp)
        XCTAssertEqual(TransactionListMenuIcon(isActive: true, isDisabled: false).iconColor, Ocean.color.colorBrandPrimaryPure)
        XCTAssertEqual(TransactionListMenuIcon(isActive: false, isDisabled: true).iconColor, Ocean.color.colorInterfaceLightDeep)
    }

    func testMenuBottomSheetReportsItsDismissal() {
        var dismissals: [Bool] = []
        let sheet = Ocean.ModalList(UIViewController())
            .withValues(["Ver detalhes", "Compartilhar comprovante", "Cancelar"].map { Ocean.CellModel(title: $0) })
            .withDismiss(true) { wasClosed in dismissals.append(wasClosed) }
            .build()

        XCTAssertTrue(sheet.swipeDismiss)
        sheet.viewWillDisappear(false)

        XCTAssertEqual(dismissals, [true], "the screen sets isMenuActive back to false when the sheet goes away")
    }

    func testModalListWithoutCompletionKeepsTheOldBehavior() {
        let sheet = Ocean.ModalList(UIViewController()).withDismiss(false).build()

        XCTAssertFalse(sheet.swipeDismiss)
        XCTAssertNil(sheet.onDismiss)
    }

    func testMenuActiveStateIsDrivenByTheScreen() {
        let parameters = OceanSwiftUI.TransactionListActionParameters(actionType: .menu)
        var notifications = 0
        let subscription = parameters.objectWillChange.sink { notifications += 1 }

        parameters.isMenuActive = true
        parameters.isMenuActive = false

        XCTAssertEqual(notifications, 2)
        subscription.cancel()
    }

    func testMenuKeepsTheRowHeightOfTheChevron() {
        func height(_ type: OceanSwiftUI.TransactionListActionParameters.ActionType) -> CGFloat {
            measuredHeight(OceanSwiftUI.TransactionListAction(parameters: .init(actionType: type,
                                                                                contentList: content(),
                                                                                amountDetails: amount())))
        }

        XCTAssertEqual(height(.menu), height(.chevron), accuracy: 0.5,
                       "the 32pt menu touch area fits inside the content height")
    }

    // MARK: - Children

    func testChildPositions() {
        typealias Position = OceanSwiftUI.TransactionListChildPosition

        XCTAssertEqual(Position.position(at: 0, count: 1), .standalone)
        XCTAssertEqual(Position.position(at: 0, count: 3), .first)
        XCTAssertEqual(Position.position(at: 1, count: 3), .middle)
        XCTAssertEqual(Position.position(at: 2, count: 3), .last)

        XCTAssertFalse(Position.standalone.hasLineAbove || Position.standalone.hasLineBelow)
        XCTAssertTrue(Position.first.hasLineBelow && !Position.first.hasLineAbove)
        XCTAssertTrue(Position.middle.hasLineAbove && Position.middle.hasLineBelow)
        XCTAssertTrue(Position.last.hasLineAbove && !Position.last.hasLineBelow)
    }

    func testChildrenDefaultToTheSmallSizesWithoutDivider() {
        let action = OceanSwiftUI.TransactionListChildActionParameters()
        let readOnly = OceanSwiftUI.TransactionListChildReadOnlyParameters()

        for parameters in [action as OceanSwiftUI.TransactionListParameters, readOnly] {
            XCTAssertEqual(parameters.contentList.size, .sm)
            XCTAssertEqual(parameters.amountDetails.size, .sm)
            XCTAssertFalse(parameters.showDivider)
            XCTAssertNil(parameters.iconColor)
            XCTAssertEqual(parameters.resolvedIconColor, Ocean.color.colorInterfaceLightDown)
        }
    }

    func testChildContentHasSpacingStackXxsExtraOfVerticalPadding() {
        let child = measuredHeight(OceanSwiftUI.TransactionListChildReadOnly(parameters: .init(contentList: content(.sm),
                                                                                               amountDetails: amount(.sm))))
        let block = measuredHeight(HStack(spacing: Ocean.size.spacingStackXxs) {
            OceanSwiftUI.ContentList(
                parameters: content(.sm).resolved(padding: .all(0), renderingStyle: .transactionListFamily)
            )
            OceanSwiftUI.AmountDetails(parameters: amount(.sm))
        })

        XCTAssertEqual(child - block, Ocean.size.spacingStackXxsExtra * 2, accuracy: 0.5)
    }

    func testChildPositionDoesNotChangeTheHeight() {
        func height(_ position: OceanSwiftUI.TransactionListChildPosition) -> CGFloat {
            measuredHeight(OceanSwiftUI.TransactionListChildAction(parameters: .init(position: position,
                                                                                     icon: Ocean.icon.placeholderSolid,
                                                                                     contentList: content(.sm),
                                                                                     amountDetails: amount(.sm))))
        }

        let standalone = height(.standalone)
        XCTAssertEqual(height(.first), standalone, accuracy: 0.5)
        XCTAssertEqual(height(.middle), standalone, accuracy: 0.5)
        XCTAssertEqual(height(.last), standalone, accuracy: 0.5)
    }

    // MARK: - Expandable

    func testExpandableWithoutHeaderKeepsTheLegacyApi() {
        let parameters = OceanSwiftUI.TransactionListExpandableParameters(parent: .init(level2: "Retenções", value1: -10),
                                                                          children: [.init(level1: "Filho")],
                                                                          bottomMessage: "Fim")

        XCTAssertNil(parameters.header)
        XCTAssertNil(parameters.slot)
        XCTAssertEqual(parameters.status, .collapsed)
        XCTAssertTrue(parameters.hasDivider)
        XCTAssertGreaterThan(measuredHeight(OceanSwiftUI.TransactionListExpandable(parameters: parameters)), 0)
    }

    func testHeaderChangesRefreshTheExpandable() {
        let header = OceanSwiftUI.TransactionListParameters(state: .loading)
        let parameters = OceanSwiftUI.TransactionListExpandableParameters(header: header)
        var notifications = 0
        let subscription = parameters.objectWillChange.sink { notifications += 1 }

        header.state = .default
        parameters.header = OceanSwiftUI.TransactionListParameters()
        parameters.header?.state = .disabled

        XCTAssertGreaterThanOrEqual(notifications, 3)
        subscription.cancel()
    }

    func testExpandableWithHeaderShowsTheSlotAndFooterOnlyWhenExpanded() {
        func expandable(_ status: OceanSwiftUI.TransactionListExpandableParameters.Status,
                        footer: String = "Additional information") -> CGFloat {
            let slot = OceanSwiftUI.TransactionListChildReadOnly(parameters: .init(contentList: content(.sm),
                                                                                   amountDetails: amount(.sm)))
            return measuredHeight(OceanSwiftUI.TransactionListExpandable(parameters: .init(bottomMessage: footer,
                                                                                           status: status,
                                                                                           header: .init(contentList: content(),
                                                                                                         amountDetails: amount()),
                                                                                           slot: AnyView(slot))))
        }

        let header = measuredHeight(OceanSwiftUI.TransactionListReadOnly(parameters: .init(contentList: content(),
                                                                                           amountDetails: amount())))

        XCTAssertEqual(expandable(.collapsed), header, accuracy: 0.5, "collapsed = header + divider, like the Read Only row")
        XCTAssertGreaterThan(expandable(.expanded), expandable(.expanded, footer: ""))
        XCTAssertGreaterThan(expandable(.expanded, footer: ""), header)
    }

    // MARK: - Caption layout (Figma `Caption` = Inline · Full width, MR-1138)

    private typealias CaptionLayout = OceanSwiftUI.TransactionListCaptionLayout

    /// Code without spaces, like the receivable unit id the full width caption was made for.
    private let codeCaption = "a3f1c9e2-7b4d-4e8a-9c21-5d6f0b8e1a27"

    /// Height one more line adds to the 12pt caption (same measure as the inline two-line test).
    private var captionLineStep: CGFloat { secondLineHeight(12) }

    private func readOnly(caption: String = "Caption",
                          icon: UIImage? = Ocean.icon.placeholderOutline,
                          state: OceanSwiftUI.TransactionListState = .default,
                          density: OceanSwiftUI.TransactionListDensity = .default,
                          amountDetails: OceanSwiftUI.AmountDetailsParameters? = nil,
                          captionLayout: CaptionLayout) -> CGFloat {
        let contentList = OceanSwiftUI.ContentListParameters(title: "Title", description: "Description", caption: caption)
        return measuredHeight(OceanSwiftUI.TransactionListReadOnly(parameters: .init(state: state,
                                                                                     icon: icon,
                                                                                     contentList: contentList,
                                                                                     amountDetails: amountDetails ?? amount(),
                                                                                     showDivider: false,
                                                                                     density: density,
                                                                                     captionLayout: captionLayout)))
    }

    func testCaptionLayoutDefaultsToInlineAndKeepsTheRow() {
        XCTAssertEqual(OceanSwiftUI.TransactionListParameters().captionLayout, .inline)
        XCTAssertEqual(OceanSwiftUI.TransactionListReadOnlyParameters().captionLayout, .inline)

        let byDefault = measuredHeight(OceanSwiftUI.TransactionListReadOnly(parameters: .init(icon: Ocean.icon.placeholderOutline,
                                                                                              contentList: content(),
                                                                                              amountDetails: amount())))
        let explicitInline = measuredHeight(OceanSwiftUI.TransactionListReadOnly(parameters: .init(icon: Ocean.icon.placeholderOutline,
                                                                                                   contentList: content(),
                                                                                                   amountDetails: amount(),
                                                                                                   captionLayout: .inline)))
        XCTAssertEqual(explicitInline, byDefault, accuracy: 0.5)

        let parameters = OceanSwiftUI.TransactionListReadOnlyParameters(contentList: content(), amountDetails: amount())
        XCTAssertEqual(parameters.resolvedContentList().caption, "Caption", "inline keeps the caption in the text column")
        XCTAssertNotNil(parameters.resolvedAmountDetails().resolvedTag)
        XCTAssertEqual(parameters.resolvedAmountDetails().additionalData, "Additional data")
        XCTAssertFalse(parameters.showsFullWidthCaption)
    }

    func testFullWidthCaptionGoesBelowTheMainRow() {
        // 16 + (21 title + 24 description) + 4 + 18 caption + 16: the caption is not beside the value.
        let fullWidth = readOnly(amountDetails: .init(amount: "R$ 0,00"), captionLayout: .fullWidth)
        XCTAssertEqual(fullWidth,
                       Ocean.size.spacingStackXs + 21 + 24 + Ocean.size.spacingStackXxxs + 18 + Ocean.size.spacingStackXs,
                       accuracy: 0.5)

        // Compact: 8 on top and below the caption.
        XCTAssertEqual(readOnly(density: .compact, amountDetails: .init(amount: "R$ 0,00"), captionLayout: .fullWidth),
                       Ocean.size.spacingStackXxs + 21 + 24 + Ocean.size.spacingStackXxxs + 18 + Ocean.size.spacingStackXxs,
                       accuracy: 0.5)

        let parameters = OceanSwiftUI.TransactionListReadOnlyParameters(contentList: content(), captionLayout: .fullWidth)
        XCTAssertEqual(parameters.resolvedContentList(captionLayout: .fullWidth).caption, "",
                       "the caption leaves the text column")
        XCTAssertTrue(parameters.showsFullWidthCaption)
    }

    func testFullWidthCaptionWrapsWithNoLineLimit() {
        let longCode = String(repeating: codeCaption.replacingOccurrences(of: "-", with: ""), count: 4)
        let oneLine = readOnly(caption: codeCaption, captionLayout: .fullWidth)
        let long = readOnly(caption: longCode, captionLayout: .fullWidth)

        // 128 characters without spaces nor hyphens in 292pt: at least 3 lines, never cut at 2.
        XCTAssertGreaterThanOrEqual(long - oneLine, captionLineStep * 2 - 1)

        let row = OceanSwiftUI.TransactionListReadOnly(parameters: .init(icon: Ocean.icon.placeholderOutline,
                                                                       contentList: .init(title: "Title", caption: longCode),
                                                                       amountDetails: .init(amount: "R$ 1.314,28"),
                                                                       captionLayout: .fullWidth))
        let size = UIHostingController(rootView: row.frame(width: width))
            .sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
        XCTAssertEqual(size.width, width, accuracy: 0.5, "a long code wraps instead of widening the row")

        // The inline caption keeps its two lines.
        XCTAssertEqual(transactionListTextLineLimit, 2)
    }

    func testFullWidthCaptionStartsAtTheMarginOrAtTheText() {
        let withIcon = OceanSwiftUI.TransactionListReadOnlyParameters(icon: Ocean.icon.placeholderOutline, captionLayout: .fullWidth)
        let withoutIcon = OceanSwiftUI.TransactionListReadOnlyParameters(captionLayout: .fullWidth)

        XCTAssertEqual(withoutIcon.fullWidthCaptionLeadingInset(spacing: Ocean.size.spacingStackXxsExtra), 0)
        XCTAssertEqual(withIcon.fullWidthCaptionLeadingInset(spacing: Ocean.size.spacingStackXxsExtra),
                       TransactionListLeadingIcon.side + Ocean.size.spacingStackXxsExtra)

        // A caption a bit wider than the text column (360 - 16 - 36 - 16) but narrower than the row
        // (360 - 32): one line without icon, two with the icon.
        let font = TransactionListFullWidthCaption.font
        var caption = ""
        while (caption as NSString).size(withAttributes: [.font: font as Any]).width < 310 { caption += "0" }

        let lineHeightOnly = readOnly(caption: "0", icon: nil, captionLayout: .fullWidth)
        XCTAssertEqual(readOnly(caption: caption, icon: nil, captionLayout: .fullWidth), lineHeightOnly, accuracy: 0.5,
                       "without icon the caption uses the whole width from the 16 margin")
        XCTAssertEqual(readOnly(caption: caption, captionLayout: .fullWidth)
                        - readOnly(caption: "0", captionLayout: .fullWidth),
                       captionLineStep, accuracy: 1, "with icon the caption starts at the text, after icon + 12")
    }

    func testFullWidthShowsOnlyTheValue() {
        let parameters = OceanSwiftUI.TransactionListReadOnlyParameters(contentList: content(),
                                                                        amountDetails: amount(type: .strikethrough),
                                                                        captionLayout: .fullWidth)
        let resolved = parameters.resolvedAmountDetails(captionLayout: .fullWidth)

        XCTAssertNil(resolved.tag)
        XCTAssertNil(resolved.resolvedTag)
        XCTAssertEqual(resolved.additionalData, "")
        XCTAssertEqual(resolved.type, .strikethrough, "the amount type stays free")
        XCTAssertEqual(resolved.amount, "R$ 10,00")
        XCTAssertEqual(resolved.strikethroughAmount, "R$ 12,00")
        XCTAssertNotNil(parameters.amountDetails.tag, "the parameters keep what was set")

        XCTAssertEqual(readOnly(amountDetails: amount(), captionLayout: .fullWidth),
                       readOnly(amountDetails: .init(amount: "R$ 10,00"), captionLayout: .fullWidth),
                       accuracy: 0.5, "tag and additional data are not drawn")
        XCTAssertEqual(readOnly(amountDetails: amount(type: .strikethrough), captionLayout: .fullWidth),
                       readOnly(amountDetails: .init(amount: "R$ 10,00"), captionLayout: .fullWidth),
                       accuracy: 0.5, "the struck value stays on the same line")
    }

    func testFullWidthCaptionColors() {
        XCTAssertEqual(OceanSwiftUI.TransactionListReadOnlyParameters(contentList: content(),
                                                                      captionLayout: .fullWidth).resolvedCaptionColor,
                       Ocean.color.colorInterfaceDarkDown)
        XCTAssertEqual(OceanSwiftUI.TransactionListReadOnlyParameters(state: .disabled,
                                                                      contentList: content(),
                                                                      captionLayout: .fullWidth).resolvedCaptionColor,
                       Ocean.color.colorInterfaceDarkUp)
        XCTAssertEqual(TransactionListFullWidthCaption.font?.pointSize, Ocean.font.fontSizeXxxs)
        XCTAssertEqual(TransactionListFullWidthCaption.font?.fontName, UIFont.baseSemiBold(size: 12)?.fontName)
    }

    func testFullWidthLoadingIsTheInlineSkeleton() {
        let loading = OceanSwiftUI.TransactionListReadOnlyParameters(state: .loading, contentList: content(),
                                                                     captionLayout: .fullWidth)
        XCTAssertFalse(loading.showsFullWidthCaption)
        XCTAssertEqual(readOnly(state: .loading, captionLayout: .fullWidth),
                       readOnly(state: .loading, captionLayout: .inline), accuracy: 0.5)
        XCTAssertEqual(readOnly(state: .loading, density: .compact, captionLayout: .fullWidth),
                       readOnly(state: .loading, density: .compact, captionLayout: .inline), accuracy: 0.5)
    }

    func testFullWidthWithoutCaptionKeepsTheRowPadding() {
        XCTAssertEqual(readOnly(caption: "", amountDetails: .init(amount: "R$ 0,00"), captionLayout: .fullWidth),
                       readOnly(caption: "", amountDetails: .init(amount: "R$ 0,00"), captionLayout: .inline),
                       accuracy: 0.5)
    }

    func testOnlyReadOnlyAndExpandableHonorTheCaptionLayout() {
        func action(_ layout: CaptionLayout) -> CGFloat {
            measuredHeight(OceanSwiftUI.TransactionListAction(parameters: {
                let parameters = OceanSwiftUI.TransactionListActionParameters(contentList: content(), amountDetails: amount(),
                                                                              showDivider: false)
                parameters.captionLayout = layout
                return parameters
            }()))
        }
        func child(_ layout: CaptionLayout) -> CGFloat {
            measuredHeight(OceanSwiftUI.TransactionListChildReadOnly(parameters: {
                let parameters = OceanSwiftUI.TransactionListChildReadOnlyParameters(contentList: content(.sm),
                                                                                     amountDetails: amount(.sm))
                parameters.captionLayout = layout
                return parameters
            }()))
        }

        XCTAssertEqual(action(.fullWidth), action(.inline), accuracy: 0.5)
        XCTAssertEqual(child(.fullWidth), child(.inline), accuracy: 0.5, "expandable children keep the inline caption")
    }

    func testExpandableHeaderHonorsTheCaptionLayout() {
        func expandable(_ layout: CaptionLayout,
                        status: OceanSwiftUI.TransactionListExpandableParameters.Status = .collapsed,
                        withSlot: Bool = false) -> CGFloat {
            let slot = OceanSwiftUI.TransactionListChildReadOnly(parameters: .init(contentList: content(.sm),
                                                                                   amountDetails: amount(.sm)))
            return measuredHeight(OceanSwiftUI.TransactionListExpandable(parameters: .init(status: status,
                                                                                           hasDivider: false,
                                                                                           header: .init(icon: Ocean.icon.placeholderOutline,
                                                                                                         contentList: .init(title: "Title",
                                                                                                                            description: "Description",
                                                                                                                            caption: codeCaption),
                                                                                                         amountDetails: amount(),
                                                                                                         captionLayout: layout),
                                                                                           slot: withSlot ? AnyView(slot) : nil)))
        }

        XCTAssertEqual(expandable(.fullWidth), readOnly(caption: codeCaption, captionLayout: .fullWidth), accuracy: 0.5,
                       "collapsed header = the Read Only row with the full width caption")
        XCTAssertEqual(expandable(.fullWidth, status: .expanded, withSlot: true) - expandable(.fullWidth),
                       expandable(.inline, status: .expanded, withSlot: true) - expandable(.inline),
                       accuracy: 0.5, "the slot rows do not change")
    }
}

private extension UIImage {
    /// Color of a 1×1 image.
    func pixelColor() -> UIColor {
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(cgImage!, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return UIColor(red: CGFloat(pixel[0]) / 255, green: CGFloat(pixel[1]) / 255,
                       blue: CGFloat(pixel[2]) / 255, alpha: CGFloat(pixel[3]) / 255)
    }
}
