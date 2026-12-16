// Switches the keyboard from Lithuanian to ABC after N seconds without a Lithuanian letter.
// Keystrokes are only compared against the letter set; nothing is stored, logged or sent.
import Carbon
import Foundation

let lithuanianID = "com.apple.keylayout.Lithuanian"
let englishID = "com.apple.keylayout.ABC"
let letters = Set("ąčęėįšųūž")

let args = CommandLine.arguments
let idle = args.firstIndex(of: "--seconds").flatMap { args.indices.contains($0 + 1) ? Double(args[$0 + 1]) : nil } ?? 20

func log(_ s: String) { FileHandle.standardError.write("\(Date()) \(s)\n".data(using: .utf8)!) }

func currentID() -> String {
    let src = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
    guard let p = TISGetInputSourceProperty(src, kTISPropertyInputSourceID) else { return "" }
    return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
}

func select(_ id: String) -> Bool {
    let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
    guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource],
          let src = list.first else { return false }
    return TISSelectInputSource(src) == noErr
}

func isLithuanianLetter(_ e: CGEvent) -> Bool {
    if e.flags.contains(.maskCommand) || e.flags.contains(.maskControl) { return false }
    var n = 0
    var buf = [UniChar](repeating: 0, count: 8)
    e.keyboardGetUnicodeString(maxStringLength: 8, actualStringLength: &n, unicodeString: &buf)
    return String(utf16CodeUnits: buf, count: n).lowercased().contains { letters.contains($0) }
}

var timer: Timer?
func restart() {
    timer?.invalidate()
    timer = nil
    guard currentID() == lithuanianID else { return }
    timer = Timer.scheduledTimer(withTimeInterval: idle, repeats: false) { _ in
        guard currentID() == lithuanianID else { return }
        let ok = select(englishID)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            log(ok && currentID() == englishID ? "switched to ABC" : "switch FAILED, current: \(currentID())")
        }
    }
}

// --selftest: checks letter detection on in-memory events; posts nothing to other apps.
if args.contains("--selftest") {
    for k in [18, 19, 24, 0, 12] as [CGKeyCode] {
        let e = CGEvent(keyboardEventSource: nil, virtualKey: k, keyDown: true)!
        e.flags = []
        print("layout=\(currentID()) key=\(k) lithuanian=\(isLithuanianLetter(e))")
    }
    exit(0)
}

var tap: CFMachPort?
if !args.contains("--no-tap") {
    if !CGPreflightListenEventAccess() { _ = CGRequestListenEventAccess() }
    tap = CGEvent.tapCreate(
        tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
        eventsOfInterest: CGEventMask(1 << CGEventType.keyDown.rawValue),
        callback: { _, type, event, _ in
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            } else if timer != nil, isLithuanianLetter(event) {
                restart()
            }
            return Unmanaged.passUnretained(event)
        }, userInfo: nil)
    guard let tap else {
        // Never switch blindly: without keystrokes we would interrupt Lithuanian typing.
        log("No Input Monitoring permission. Allow LTAutoSwitch in System Settings > Privacy & Security > Input Monitoring. Retrying.")
        sleep(10)
        exit(1) // launchd starts it again
    }
    CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
}

DistributedNotificationCenter.default().addObserver(
    forName: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
    object: nil, queue: .main) { _ in restart() }

log("running, idle limit \(idle)s")
restart()
RunLoop.main.run()
