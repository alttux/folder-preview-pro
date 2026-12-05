import AppKit

var screenshotPath: String?
var previewPath: String?

let args = CommandLine.arguments
var index = 1
while index < args.count {
    let arg = args[index]
    if arg == "--screenshot", index + 1 < args.count {
        screenshotPath = args[index + 1]
        index += 2
        continue
    }
    if arg == "--preview", index + 1 < args.count {
        previewPath = args[index + 1]
        index += 2
        continue
    }
    index += 1
}

let app = NSApplication.shared
let delegate = AppDelegate(screenshotOutputPath: screenshotPath, previewFolderPath: previewPath)
app.delegate = delegate
app.run()
