// Asks the brain which of a few controls a request means. Every kind of trouble, from no brain to a
// slow or doubtful answer, comes back as nil, and the request goes on to the model.

import Foundation

enum Picker {
    /// How sure the brain has to be, from 0 to 1.
    private static let sure = 0.7
    /// Seconds, with starting the brain if need be.
    private static let patience = 4.0

    static func pick(_ request: String, target: String, from list: Shortlist, app: String, window: String) async -> Control? {
        guard !list.controls.isEmpty, Permission.key.isGranted else { return nil }
        let items = zip(list.controls, list.places).enumerated().map { place, item in
            ["id": place + 1, "role": item.0.kind, "label": item.0.label, "place": item.1] as [String: Any]
        }
        let body: [String: Any] = ["text": String(request.prefix(2000)), "target": String(target.prefix(500)), "app": String(app.prefix(200)), "window": String(window.prefix(500)), "items": items]
        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        let once = Once<Int?>()
        // The brain may still be starting when this gives up; it goes on, because the model needs it next.
        Task.detached { once.give(await send(data)) }
        let picked = await once.wait(atMost: patience, otherwise: nil)
        guard let picked, list.controls.indices.contains(picked - 1) else { return nil }
        return list.controls[picked - 1]
    }

    private static func send(_ body: Data) async -> Int? {
        guard let brain = try? await Brain.shared.find(), let url = brain.address(of: "pick") else { return nil }
        var request = URLRequest(url: url, timeoutInterval: patience)
        request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(brain.token)", forHTTPHeaderField: "Authorization")
        guard let (data, response) = try? await session.data(for: request), (response as? HTTPURLResponse)?.statusCode == 200,
              let answer = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let id = answer["id"] as? Int, let confidence = answer["confidence"] as? Double, confidence >= sure else { return nil }
        return id
    }

    private static let session = URLSession(configuration: .ephemeral)
}
