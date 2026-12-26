// Whether Sarvam knows a key. The request asks for nothing, so no model runs: a known key is told that
// the request is incomplete, and an unknown one is turned away.

import Foundation

enum KeyCheck {
    enum Result { case known, unknown, noAnswer }

    static func ask(_ key: String) async -> Result {
        var request = URLRequest(url: URL(string: "https://api.sarvam.ai/v2/systemone")!, timeoutInterval: 8)
        request.httpMethod = "POST"
        request.setValue(key, forHTTPHeaderField: "api-subscription-key")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = Data("{}".utf8)
        guard let (_, reply) = try? await URLSession(configuration: .ephemeral).data(for: request), let status = (reply as? HTTPURLResponse)?.statusCode else { return .noAnswer }
        switch status {
        case 401, 403: return .unknown
        case 200..<500: return .known
        default: return .noAnswer
        }
    }
}
