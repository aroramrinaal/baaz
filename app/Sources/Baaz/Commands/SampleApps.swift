// The apps that `Baaz rules --check` pretends are installed.

import Foundation

enum SampleApps {
    static let index = AppIndex([
        ("com.apple.Safari", "Safari"), ("com.google.Chrome", "Google Chrome"), ("net.whatsapp.WhatsApp", "WhatsApp"), ("com.apple.Notes", "Notes"),
        ("com.apple.mail", "Mail"), ("com.apple.Music", "Music"), ("com.apple.finder", "Finder"), ("com.apple.systempreferences", "System Settings"),
        ("com.microsoft.VSCode", "Visual Studio Code"), ("com.microsoft.Word", "Microsoft Word"), ("com.apple.calculator", "Calculator"),
        ("com.apple.MobileSMS", "Messages"), ("com.adobe.Photoshop", "Adobe Photoshop 2026"), ("com.apple.AppStore", "App Store"),
        ("com.example.one.Paint", "Paint"), ("com.example.two.Paint", "Paint"), ("com.apple.TextEdit", "TextEdit"),
    ].map { (MacApp(id: $0.0, name: $0.1, url: URL(fileURLWithPath: "/Applications/\($0.1).app")), [$0.1]) })
}
