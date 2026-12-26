// Websites where Return sends what is written, and names of fields that sound like a chat.

import Foundation

enum ChatSites {
    static func has(_ host: String) -> Bool {
        let host = host.lowercased()
        return hosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    static func soundsLikeOne(_ label: String) -> Bool { !words.isDisjoint(with: Spelling.words(label)) }

    private static let hosts = [
        "web.whatsapp.com", "mail.google.com", "chat.google.com", "messages.google.com", "messenger.com", "facebook.com", "instagram.com", "x.com", "twitter.com",
        "linkedin.com", "web.telegram.org", "slack.com", "discord.com", "teams.microsoft.com", "teams.live.com", "teams.cloud.microsoft", "outlook.live.com",
        "outlook.office.com", "outlook.office365.com", "outlook.cloud.microsoft", "reddit.com", "snapchat.com", "arattai.in", "signal.me", "intercom.com",
    ]
    private static let words = Set("chat message messages reply comment ask prompt send sandesh jawab संदेश मैसेज जवाब टिप्पणी".split(separator: " ").map { Spelling.plain(String($0)) })
}
