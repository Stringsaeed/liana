import AppKit

enum LaunchReason {
    case openedByUser
    case loginItem
    case link

    @MainActor
    init(_ notification: Notification) {
        let isPlainLaunch = notification.userInfo?[NSApplication.launchIsDefaultUserInfoKey] as? Bool ?? true
        let event = NSAppleEventManager.shared().currentAppleEvent
        let isLoginItem = event?.eventID == kAEOpenApplication
            && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem

        self = isLoginItem ? .loginItem : isPlainLaunch ? .openedByUser : .link
    }
}
