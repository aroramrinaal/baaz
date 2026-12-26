// Commands that lose something or change the Mac. Any other command the user has asked for just runs.

import Foundation

enum ShellRisk {
    static func isRisky(_ line: String) -> Bool {
        let line = line.lowercased()
        return line.contains(words) || line.contains(git) || line.contains(piped) || line.contains(clobbers)
    }

    nonisolated(unsafe) private static let words = #/(^|[\s;&|(`\/])(rm|rmdir|sudo|su|dd|mkfs\S*|shred|truncate|kill|killall|pkill|shutdown|reboot|halt|diskutil|chmod|chown|csrutil|launchctl|defaults|eval|crontab|drop|publish|-delete|delete|uninstall|destroy|prune)(\s|$)/#
    nonisolated(unsafe) private static let git = #/git\s+(.*\s)?(-f|--force\S*|--hard|clean|-d|restore|rebase|checkout\s+(--|\.))(\s|$)/#
    nonisolated(unsafe) private static let piped = #/\|\s*(\S*/)?(ba|z|da|fi)?sh\b/#
    nonisolated(unsafe) private static let clobbers = #/(^|[^>])>(\s*[^>&\s])/#
}
