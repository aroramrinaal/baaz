// Websites, and apps made of them, where what is written goes to an AI and not to a person. The risk
// check takes a prompt for a message to somebody, so Return in there is decided here.

import Foundation

enum AssistantSites {
    static func has(_ host: String) -> Bool {
        let host = host.lowercased().replacing(#/^www\./#, with: "")
        return hosts.contains(host)
    }

    private static let hosts: Set<String> = [
        "claude.ai", "chatgpt.com", "gemini.google.com", "aistudio.google.com", "perplexity.ai", "copilot.microsoft.com", "grok.com", "chat.deepseek.com", "indus.sarvam.ai",
    ]
}
