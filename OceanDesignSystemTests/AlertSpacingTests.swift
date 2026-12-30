//
//  AlertSpacingTests.swift
//  OceanDesignSystemTests
//
//  Copyright © 2026 Blu Pagamentos. All rights reserved.
//

import XCTest
import SwiftUI
import OceanTokens
@testable import OceanComponents

/// Spacing of the short description `Alert` against Figma (3505:54260 and 12890:75305): 8pt between the
/// icon and the text, 12pt between the text and the link.
final class AlertSpacingTests: XCTestCase {

    override func setUp() {
        super.setUp()
        Ocean.installFonts()
    }

    // MARK: - Helpers

    private func measuredSize<V: View>(_ view: V) -> CGSize {
        UIHostingController(rootView: view.fixedSize()).sizeThatFits(in: CGSize(width: 1000, height: 1000))
    }

    private func alert(withIcon: Bool = true, actionText: String = "") -> OceanSwiftUI.Alert {
        OceanSwiftUI.Alert { view in
            view.parameters.title = "Title"
            view.parameters.text = "A description wider than the link"
            view.parameters.status = .warning
            view.parameters.style = .shortDescription
            view.parameters.withIcon = withIcon
            view.parameters.actionType = .link
            view.parameters.actionText = actionText
        }
    }

    // MARK: - Tests

    func testIconSitsSpacingStackXxsFromTheText() {
        let gap = measuredSize(alert()).width - measuredSize(alert(withIcon: false)).width - 24

        XCTAssertEqual(gap, Ocean.size.spacingStackXxs, accuracy: 0.5)
    }

    func testLinkSitsSpacingStackXxsExtraBelowTheText() {
        let link = measuredSize(OceanSwiftUI.Link.primaryTiny { view in
            view.parameters.text = "Label"
            view.parameters.type = .chevron
        })
        // Without the icon the height is only the text block, never the icon.
        let gap = measuredSize(alert(withIcon: false, actionText: "Label")).height
            - measuredSize(alert(withIcon: false)).height
            - link.height

        XCTAssertEqual(gap, Ocean.size.spacingStackXxsExtra, accuracy: 0.5)
    }
}
