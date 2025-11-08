import AppKit

// This is the main entry point for the application
// No @main attribute needed, just a plain main() function
@discardableResult
func main() -> Int32 {
    autoreleasepool {
        let delegate = AppDelegate()
        NSApplication.shared.delegate = delegate
        return NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
    }
}

// Call main() at the top level
_ = run()
