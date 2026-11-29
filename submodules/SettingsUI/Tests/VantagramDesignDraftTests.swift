import Foundation
import XCTest
#if canImport(SettingsUI)
@testable import SettingsUI
#endif

final class VantagramDesignDraftTests: XCTestCase {
    func testPreviewDoesNotWriteUntilSaved() throws {
        let name = "VantagramDraftTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        var draft = VantagramDesignDraft(defaults: defaults)
        draft.bubbleRadius = 12.0
        draft.interfaceFont = "serif"
        XCTAssertNil(defaults.object(forKey: "vantagram.design.bubbleRadius"))
        XCTAssertNil(defaults.object(forKey: "vantagram.ui.fontDesign"))
        draft.save(defaults: defaults)
        XCTAssertEqual(VantagramDesignDraft(defaults: defaults), draft)
    }

    func testSavingAppearancePreservesPrivacyAndArchiveSettings() throws {
        let name = "VantagramDraftTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(true, forKey: "vantagram.ghost.hideRead")
        defaults.set(true, forKey: "vantagram.archive.keepDeleted")
        defaults.set("trash.fill", forKey: "vantagram.archive.deletedIcon")
        defaults.set("serif", forKey: "vantagram.ui.fontDesign")
        VantagramDesignDraft().save(defaults: defaults)
        XCTAssertTrue(defaults.bool(forKey: "vantagram.ghost.hideRead"))
        XCTAssertTrue(defaults.bool(forKey: "vantagram.archive.keepDeleted"))
        XCTAssertEqual(defaults.string(forKey: "vantagram.archive.deletedIcon"), "trash.fill")
        XCTAssertEqual(VantagramDesignDraft(defaults: defaults), VantagramDesignDraft())
    }

    func testImportedValuesCannotBreakPreviewGeometry() throws {
        let name = "VantagramDraftTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(10.0, forKey: "vantagram.design.avatarRadius")
        defaults.set(-50.0, forKey: "vantagram.design.listAvatarScale")
        defaults.set(1000.0, forKey: "vantagram.design.listRowPadding")
        defaults.set("unknown", forKey: "vantagram.ui.fontDesign")
        let draft = VantagramDesignDraft(defaults: defaults)
        XCTAssertEqual(draft.avatarRadius, 0.5)
        XCTAssertEqual(draft.listAvatarScale, 0.5)
        XCTAssertEqual(draft.listRowPadding, 14.0)
        XCTAssertEqual(draft.interfaceFont, "default")
        XCTAssertEqual(draft.bubbleRadius, -1.0)
    }
}

#if VANTAGRAM_STANDALONE_TESTS
@main
private struct VantagramDesignDraftTestRunner {
    static func main() {
        XCTMain([testCase([
            ("testPreviewDoesNotWriteUntilSaved", VantagramDesignDraftTests.testPreviewDoesNotWriteUntilSaved),
            ("testSavingAppearancePreservesPrivacyAndArchiveSettings", VantagramDesignDraftTests.testSavingAppearancePreservesPrivacyAndArchiveSettings),
            ("testImportedValuesCannotBreakPreviewGeometry", VantagramDesignDraftTests.testImportedValuesCannotBreakPreviewGeometry)
        ])])
    }
}
#endif
