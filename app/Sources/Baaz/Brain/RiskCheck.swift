// Asks the brain how risky one action is. Every kind of trouble, from no brain to a slow or odd answer,
// comes back as nil, and nil means that the user is asked.

import Foundation

enum RiskCheck {
    /// Seconds; the brain itself gives up a little earlier.
    private static let patience = 1.4

    /// True when the user should be asked first.
    static func needsYes(_ deed: Deed, at place: Place, for request: String) async -> Bool? {
        guard let body = try? JSONSerialization.data(withJSONObject: words(deed, at: place, for: request)) else { return nil }
        let once = Once<Bool?>()
        let asking = Task.detached { once.give(await send(body)) }
        defer { asking.cancel() }
        return await once.wait(atMost: patience, otherwise: nil)
    }

    /// All that leaves the Mac for a check.
    static func words(_ deed: Deed, at place: Place, for request: String) -> [String: Any] {
        func clean(_ text: String, _ most: Int) -> String { String(Secrets.masked(text).prefix(most)) }
        return [
            "action": clean(deed.words(at: place), 300), "request": clean(request, 1000), "app": clean(place.appName, 200), "window": clean(place.window, 300),
            "site": clean(place.sites.first ?? "", 200), "dialog": clean(place.dialog, 1000), "role": place.spot.kind, "label": clean(place.spot.label, 160),
        ]
    }

    private static func send(_ body: Data) async -> Bool? {
        guard let brain = try? await Brain.shared.find(), let url = brain.address(of: "risk") else { return nil }
        var request = URLRequest(url: url, timeoutInterval: patience)
        request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(brain.token)", forHTTPHeaderField: "Authorization")
        guard let (data, response) = try? await session.data(for: request), (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return read(data)
    }

    /// Only a real score together with a clear answer counts.
    static func read(_ data: Data) -> Bool? {
        guard let answer = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let score = answer["score"] as? Double, (0...1).contains(score), let asks = answer["needs_confirmation"] as? Bool else { return nil }
        return asks
    }

    private static let session = URLSession(configuration: .ephemeral)
}
