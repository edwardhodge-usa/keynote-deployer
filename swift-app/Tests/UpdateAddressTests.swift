import Foundation
import Testing

@Test func theBuiltAppKnowsWhereItsUpdatesAre() throws {
    let address = try #require(Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String)
    let url = try #require(URL(string: address))
    #expect(url.scheme == "https" && url.host()?.isEmpty == false, "an xcconfig cuts a value at //: \(address)")
    #expect(url.lastPathComponent == "appcast.xml")
}
