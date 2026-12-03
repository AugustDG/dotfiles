// Keeps ~/.local/state/alacritty/theme.toml in sync with the macOS appearance,
// including Auto mode. alacritty.toml imports that file and live-reloads it.
// Built and run as a LaunchAgent by the alacritty module's post_install hook.
import AppKit

let home = FileManager.default.homeDirectoryForCurrentUser
let themes = home.appendingPathComponent(".config/alacritty/themes")
let target = home.appendingPathComponent(".local/state/alacritty/theme.toml")
let lightTheme = themes.appendingPathComponent("tomorrow.toml")
let darkTheme = themes.appendingPathComponent("iterm2-default.toml")

func apply(_ appearance: NSAppearance) {
    let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    guard let theme = try? Data(contentsOf: dark ? darkTheme : lightTheme) else { return }
    if (try? Data(contentsOf: target)) == theme { return }
    try? FileManager.default.createDirectory(
        at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? theme.write(to: target, options: .atomic)
}

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let observation = app.observe(\.effectiveAppearance, options: [.initial, .new]) { app, _ in
    apply(app.effectiveAppearance)
}
app.run()
