import XCTest
@testable import TinodeSDK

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
        let encoded = String(decoding: data, as: UTF8.self)
        XCTAssertFalse(encoded.contains("\"photo3\""))
        XCTAssertFalse(encoded.contains("\"photo4\""))
        let saved = try decoder.decode(TheCard.self, from: data)
        XCTAssertEqual(saved.photo2?.data, Data([2]))
        XCTAssertEqual(saved.dmCount, 4)
        XCTAssertEqual(saved.dmLeft, 1)

        let smaller = TheCard(fn: "A")
        smaller.photo = card.photo
        smaller.dmCount = 1
        smaller.dmLeft = 4
        XCTAssertTrue(saved.merge(with: smaller))
        XCTAssertEqual(saved.photo?.data, Data([1]))
        XCTAssertNil(saved.photo2)
        XCTAssertEqual(saved.dmCount, 1)
        XCTAssertEqual(saved.dmLeft, 4)

        let rejoined = TheCard()
        rejoined.dmLeft = 0
        XCTAssertTrue(saved.merge(with: rejoined))
        XCTAssertEqual(saved.dmLeft, 0)
        XCTAssertEqual(saved.dmCount, 1)
        XCTAssertEqual(saved.photo?.data, Data([1]))
    }

    func testTitleOnlyDMSnapshotClearsCachedPhotos() throws {
        let topic = try XCTUnwrap(
            Tinode.newTopic(withTinode: nil, forTopic: "grpTest")
                as? DefaultComTopic
        )
        let cached = TheCard(fn: "Sam, Lee")
        cached.photo = Photo(data: Data([1]), ref: nil)
        cached.photo2 = Photo(data: Data([2]), ref: nil)
        topic.pub = cached

        let snapshot = try JSONDecoder().decode(
            DefaultDescription.self,
            from: Data(#"{"type":"DM","subcnt":1,"public":{"fn":"Me"}}"#.utf8)
        )
        topic.update(desc: snapshot)

        XCTAssertEqual(topic.pub?.fn, "Me")
        XCTAssertNil(topic.pub?.photo)
        XCTAssertNil(topic.pub?.photo2)
    }

    func testTitleOnlyDMSubscriptionClearsCachedPhotos() throws {
        let topic = try XCTUnwrap(
            Tinode.newTopic(withTinode: nil, forTopic: "grpTest")
                as? DefaultComTopic
        )
        let cached = TheCard(fn: "Sam")
        cached.photo = Photo(data: Data([1]), ref: nil)
        topic.pub = cached

        let sub = try JSONDecoder().decode(DefaultSubscription.self,
            from: Data(#"{"type":"DM","public":{"fn":"Me"}}"#.utf8))
        topic.update(sub: sub)

        XCTAssertEqual(topic.pub?.fn, "Me")
        XCTAssertNil(topic.pub?.photo)
    }

    func testPartialCardUpdatePreservesCachedPhotos() {
        let card = TheCard(fn: "Sam")
        card.photo = Photo(data: Data([1]), ref: nil)
        card.photo2 = Photo(data: Data([2]), ref: nil)
        XCTAssertTrue(card.merge(with: TheCard(fn: "New name")))
        XCTAssertEqual(card.photo?.data, Data([1]))
        XCTAssertEqual(card.photo2?.data, Data([2]))
    }
}
