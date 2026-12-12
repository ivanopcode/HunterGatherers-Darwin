import Foundation
import Testing
@testable import TundraClans

@Suite("Online room codes")
struct OnlineRoomCodeTests {
    @Test func normalizesUserInputForCrossPlatformJoining() {
        #expect(OnlineRoomCode.normalize(" ab-cd 12\n") == "ABCD12")
        #expect(OnlineRoomCode.normalize("abcdefghijklmnop") == "ABCDEFGHIJKL")
    }

    @Test func generatedCodesUseTheCanonicalFormat() {
        let code = OnlineRoomCode.generate()
        #expect(code.count == OnlineRoomCode.generatedLength)
        #expect(OnlineRoomCode.normalize(code) == code)
    }

    @Test func socketURLPreservesSecretAndReplacesRoutingParameters() throws {
        let base = try #require(URL(string: "wss://relay.example.net/ws?secret=s3cr3t&room=old&client=old"))
        let url = try RelayServerConfig(baseURL: base).socketURL(room: "ABC123", clientID: "client-1")
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let values = Dictionary(uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value) })

        #expect(values["secret"] == "s3cr3t")
        #expect(values["room"] == "ABC123")
        #expect(values["client"] == "client-1")
    }

    @Test func placeholderServerFailsBeforeOpeningASocket() throws {
        let base = try #require(URL(string: "wss://tundra-mp.example.com/ws"))

        #expect(throws: RelayServerConfigError.notConfigured) {
            _ = try RelayServerConfig(baseURL: base).socketURL(room: "ABC123", clientID: "client-1")
        }
    }
}
