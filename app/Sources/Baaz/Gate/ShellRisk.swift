// Commands that lose something, change the Mac, or put keys and passwords on the screen, which the model sees. Any other command the user has asked for just runs.

import Foundation

enum ShellRisk {
    static func isRisky(_ line: String) -> Bool {
        let line = line.lowercased()
        return line.contains(words) || line.contains(git) || line.contains(piped) || line.contains(clobbers) || showsSecrets(line)
    }

    static func showsSecrets(_ line: String) -> Bool { line.contains(settings) || line.contains(variables) || line.contains(searches) }

    /// Printing a whole file that often holds keys, all variables, or a search for keys. Looking for an alias is fine.
    nonisolated(unsafe) private static let settings = #/(^|[\s;&|(`\/])(cat|less|more|head|tail|bat|strings|nl|tac|sed|awk|open|code|vi|vim|nvim|nano|pbcopy)\s[^;&|]*(\.(zshrc|zshenv|zprofile|bashrc|bash_profile|profile|netrc|npmrc|pypirc|pem|key|env)\b|\.env\.|\.ssh\/|\.aws\/|id_(rsa|ed25519|ecdsa)|credentials)/#
    nonisolated(unsafe) private static let variables = #/(^|[;&|(`])\s*(env|printenv|export|set|declare|typeset)\s*($|[;&|]|-p)|\$\{?\w*(key|token|secret|passw)|security\s+(find|dump)/#
    nonisolated(unsafe) private static let searches = #/(grep|rg|ag|ack)\s[^;&|]*(key|token|secret|passw|export|sarvam|['"]{2}|['"]\.['"])/#

    nonisolated(unsafe) private static let words = #/(^|[\s;&|(`\/])(rm|rmdir|sudo|su|dd|mkfs\S*|shred|truncate|kill|killall|pkill|shutdown|reboot|halt|diskutil|chmod|chown|csrutil|launchctl|defaults|eval|crontab|drop|publish|-delete|delete|uninstall|destroy|prune)(\s|$)/#
    nonisolated(unsafe) private static let git = #/git\s+(.*\s)?(-f|--force\S*|--hard|clean|-d|restore|rebase|checkout\s+(--|\.))(\s|$)/#
    nonisolated(unsafe) private static let piped = #/\|\s*(\S*/)?(ba|z|da|fi)?sh\b/#
    nonisolated(unsafe) private static let clobbers = #/(^|[^>])>(\s*[^>&\s])/#
}
