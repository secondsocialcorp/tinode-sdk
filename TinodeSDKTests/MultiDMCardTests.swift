import XCTest
import TinodeSDK

final class MultiDMCardTests: XCTestCase {
    func testProfileRoundTripAndSmallerMembership() throws {
        let json = """
        {
          "fn": "A, B, C, D", "dmCount": 4, "dmLeft": 1,
          "photo": {"data": "AQ=="}, "photo2": {"data": "Ag=="},
          "photo3": {"data": "Aw=="}, "photo4": {"data": "BA=="}
        }
        """
        let decoder = JSONDecoder()
        let card = try decoder.decode(TheCard.self, from: Data(json.utf8))
        let copy = card.copy()
        XCTAssertFalse(copy.photo2 === card.photo2)
        let data = try JSONEncoder().encode(copy)
        let saved = try decoder.decode(TheCard.self, from: data)
        XCTAssertEqual(saved.photo2?.data, Data([2]))
        XCTAssertEqual(saved.photo3?.data, Data([3]))
        XCTAssertEqual(saved.photo4?.data, Data([4]))
        XCTAssertEqual(saved.dmCount, 4)
        XCTAssertEqual(saved.dmLeft, 1)

        let smaller = TheCard(fn: "A")
        smaller.photo = card.photo
        smaller.dmCount = 1
        smaller.dmLeft = 4
        XCTAssertTrue(saved.merge(with: smaller))
        XCTAssertEqual(saved.photo?.data, Data([1]))
        XCTAssertNil(saved.photo2)
        XCTAssertNil(saved.photo3)
        XCTAssertNil(saved.photo4)
        XCTAssertEqual(saved.dmCount, 1)
        XCTAssertEqual(saved.dmLeft, 4)

        let rejoined = TheCard()
        rejoined.dmLeft = 0
        XCTAssertTrue(saved.merge(with: rejoined))
        XCTAssertEqual(saved.dmLeft, 0)
        XCTAssertEqual(saved.dmCount, 1)
        XCTAssertEqual(saved.photo?.data, Data([1]))
    }
}
