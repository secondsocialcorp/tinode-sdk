import XCTest
@testable import TinodeSDK

final class MultiDMCardTests: XCTestCase {
    func testProfileRoundTripAndSmallerMembership() throws {
        let json = """
        {
          "fn": "A, B, C, D",
          "photo": {"data": "AQ=="}, "photo2": {"data": "Ag=="}
        }
        """
        let decoder = JSONDecoder()
        let card = try decoder.decode(TheCard.self, from: Data(json.utf8))
        let copy = card.copy()
        XCTAssertFalse(copy.photo2 === card.photo2)
        let data = try JSONEncoder().encode(copy)
        let saved = try decoder.decode(TheCard.self, from: data)
        XCTAssertEqual(saved.photo2?.data, Data([2]))

        let smaller = TheCard(fn: "A")
        smaller.photo = card.photo
        XCTAssertTrue(saved.merge(with: smaller))
        XCTAssertEqual(saved.photo?.data, Data([1]))
        XCTAssertNil(saved.photo2)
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
