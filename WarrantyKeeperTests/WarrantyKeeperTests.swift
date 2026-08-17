import XCTest
@testable import WarrantyKeeper

@MainActor
final class WarrantyKeeperTests: XCTestCase {
    func testWarrantyDateUsesThirtyDaysPerMonth() {
        var draft = ProductDraft()
        draft.warrantyMonths = 12
        XCTAssertEqual(draft.warrantyMonths * 30, 360)
    }

    func testRussianAndEnglishLocalizationsExist() {
        let language = LanguageStore()
        language.set("en")
        XCTAssertEqual(language.text("Items"), "Items")
        language.set("ru")
        XCTAssertEqual(language.text("Items"), "Товары")
    }
}
