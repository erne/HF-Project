
//  PreferencesController.swift
//  Hide Folders
//
//  Created by Erne on 26-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

// MARK: - Preferences

/**
 Namespace for preferences related names.
 */
struct Preferences {
    /**
     Namespace for preferences keys.
     */
    struct Key {
        /**
         The registered key, stored value is a bool.
         */
        static let isCool = "isCool"
        /**
         How many times the app was launched key, stored value is an integer.
         */
        static let timesLaunched = "MenuIDS"  // hide this info with fake name
        /**
         Should we start with a welcome window key, stored value is a bool.
         */
        static let showWelcome = "ShowWelcome"
        /**
         Did we already check for legacy data key, stored value is a bool.
         */
        static let checkedForLegacyData = "CheckForLegacyData"
        /**
         Should we make items visible at launch key, stored value is a bool.
         */
        static let makeItemsVisibleAtLaunch = "MakeItemsVisibleAtLaunch"
        /**
         Should we make items invisible on quit key, stored value is a bool.
         */
        static let makeItemsInvisibleAtQuit = "MakeItemsInvisibleAtQuit"
        /**
         Should we make items visible when double clicked key, stored value is a bool.
         */
        static let makeItemsVisibleAtDoubleClick = "MakeItemsVisibleAtDoubleClick"
        /**
         Should we automatically check for updates key, stored value is a bool.
         */
        static let autoCheckForUpdates = "AutoCheckForUpdates"
        /**
         Last version check key, stored value is a date.
         */
        static let lastUpdatesCheck = "LastUpdatesCheck"
        /**
         The last selected preference pane key, stored value is a string identifier.
         */
        static let selectedPane = "SelectedPreferencesPane"
        
    }

}

// MARK: - Extend the Tab View controller.

extension NSTabViewController {
    /**
     Get the index of the tab with a given identifier.
     - parameter identifier
     The string identifying the wanted tab.
     - returns
     The index of the wanted tab or 0 if not found, assuming at least 1 tab is present ;-)
     */
    func tabItemIndex(for identifier: String) -> Int {
        return (0..<tabViewItems.count).first {
            (tabViewItems[$0].identifier as? String) == identifier
            } ?? 0
    }

}

// MARK: - Preferences root controller

class PreferencesController: NSTabViewController {

    /**
     Namespace for tab identifiers.
     */
    struct PaneIdentifier {
        static let generalPane = "GeneralPane"
        static let updatesPane = "UpdatesPane"
        static let registrationPane = "RegistrationPane"
    }
    
    /**
     Enum to convert tags to tab identifiers
     */
    enum PaneTag: Int {
        case generalPane
        case updatesPane
        case registrationPane
        
        var paneIdentifier: String {
            switch self {
            case .generalPane:
                return PaneIdentifier.generalPane
            case .updatesPane:
                return PaneIdentifier.updatesPane
            case .registrationPane:
                return PaneIdentifier.registrationPane
            }
        }
    }

    /**
     Keep the App delegate handy.
     */
    fileprivate var appDelegate: AppDelegate {
        return NSApp.delegate as! AppDelegate
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        guard let identifier = UserDefaults.standard.string(forKey: Preferences.Key.selectedPane) else { return }
        // start with last selected pane
        selectTab(forIdentifier: identifier)
        
    }
    
    override func viewWillAppear() {
        // configure window
        if let window = view.window {
            window.styleMask = window.styleMask.subtracting(.resizable)
        }
    }
    
    override func viewWillDisappear() {
        super.viewWillDisappear()
        guard let identifier = tabViewItems[selectedTabViewItemIndex].identifier as? String else { return }
        // store the last selected pane
        UserDefaults.standard.set(identifier, forKey: Preferences.Key.selectedPane)
    }
    
    override func addTabViewItem(_ tabViewItem: NSTabViewItem) {
        super.addTabViewItem(tabViewItem)
        // inject ourself as the represented object into the tab view controller
        tabViewItem.viewController?.representedObject = self
    }
    
    func tabItemIndex(forTag tag: PaneTag) -> Int {
        return tabItemIndex(for: tag.paneIdentifier)
    }
    
    func selectTab(forTag tag: PaneTag) {
        selectedTabViewItemIndex = tabItemIndex(forTag: tag)
    }
    
    func selectTab(forIdentifier identifier: String) {
        selectedTabViewItemIndex = tabItemIndex(for: identifier)
    }

    
}

// MARK: - Preferences tab view controllers

/**
 Common superclass for preferences tab view items.
 */
class PreferencesTabViewItemViewController: NSViewController {
    var preferencesController: PreferencesController {
        guard let controller = representedObject as? PreferencesController else { fatalError("No valid Preferences Controller") }
        return controller
    }
    var appDelegate: AppDelegate {
        return preferencesController.appDelegate
    }
}

// MARK: - General

/**
 General Tab.
 */
class GeneralViewController: PreferencesTabViewItemViewController {
    @IBAction func makeVisibleAtLaunchAction(_ sender: NSButton) {
        if !appDelegate.isCool,
            sender.state == NSOnState {
            AlertManager.showAlert(for: .proFeature(.makeVisibleItemsAtLaunch),
                                   in: view.window,
                                   completionHandler: Registration.proFeatureHandler)
            UserDefaults.standard.set(false, forKey: Preferences.Key.makeItemsVisibleAtLaunch)
        }
    }
}

// MARK: - Version check

/**
 Version check tab.
 */
class VersionCheckViewController: PreferencesTabViewItemViewController {
    
    dynamic var updateDetails = ""
    dynamic var updateStatus: String {
        if let date = UserDefaults.standard.value(forKey: VersionCheck.Key.lastUpdatesCheck) as? Date {
            let dateString = DateFormatter.localizedString(from: date, dateStyle: .full, timeStyle: .short)
            let labelString = NSLocalizedString("Last checked", comment: "Last checked")
            return "\(labelString): \(dateString)"
        }
        return ""
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // observe the version check notification
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(versionCheckDidRun(_:)),
                                               name: VersionCheck.notification,
                                               object: nil)
        
    }
    
    func versionCheckDidRun(_ notification: Notification) {
        // trigger status update
        willChangeValue(forKey: #keyPath(updateStatus))
        didChangeValue(forKey: #keyPath(updateStatus))
        
        // get the version dictionary
        guard let versionDictionary = notification.userInfo as? [String: Any] else { return }
        
        var details = ""
        
        // look for an error object in it
        if let error = versionDictionary[VersionCheck.Key.error] as? NSError,
            let description = error.userInfo[NSLocalizedDescriptionKey] as? String {
            details = "\(description) \(error.localizedRecoverySuggestion ?? "")"
        } else {
            // no error, a new version has been found
            // get its version number
            if let versionString = versionDictionary[VersionCheck.Key.latestVersion] as? String {
                details = String.localizedStringWithFormat(NSLocalizedString("New version %@ available.", tableName: "Registration", comment: "New version available"), versionString)
            }
        }
        
        DispatchQueue.main.async {
            // interface binded, perform on main queue
            self.updateDetails = details
        }
    }
    
    deinit {
        // remove observation of the version check notification
        NotificationCenter.default.removeObserver(self, name: VersionCheck.notification, object: nil)
    }
    
}

// MARK: - Registration

/**
 registration tab.
 */
class RegistrationViewController: PreferencesTabViewItemViewController {
    
    /**
     Use this context to get informed whenever the app registration status changes.
     */
    var KVO_CONTEXT_IS_COOL_CHANGED = 0
    
    /**
     Useful enum to deliver appropriate localized strings.
     */
    enum LocalizedString {
        case register
        case registerTip
        case unregister
        case unregisterTip
        
        var string: String {
            switch self {
            case .register:
                return NSLocalizedString("Register", tableName: "Registration", comment: "Register")
            case .registerTip:
                return NSLocalizedString("Remove the registration license", tableName: "Registration", comment: "Remove the registration license")
            case .unregister:
                return NSLocalizedString("Unregister This Copy", tableName: "Registration", comment: "Unregister This Copy")
            case .unregisterTip:
                return NSLocalizedString("Remove the registration license", tableName: "Registration", comment: "Remove the registration license")
            }
        }
        
    }

    @IBOutlet weak var nameTextField: NSTextField!
    @IBOutlet weak var codeTextField: NSTextField!

    // MARK: bindings triggers
    
    override class func keyPathsForValuesAffectingValue(forKey key: String) -> Set<String> {
        var set = super.keyPathsForValuesAffectingValue(forKey: key)
        
        // build a predicate that will check if the passed key is one of the registration related UI objects
        let predicate = NSPredicate(format: "SELF IN %@", [#keyPath(registrationButtonEnabled),
                                                           #keyPath(registrationButtonTitle),
                                                           #keyPath(registrationButtonTip)])
        if predicate.evaluate(with: key) {
            // key passed the predicate test, link it to the registration tab index value
            set.insert(#keyPath(registrationTabIndex))
        }

        return set
    }
    
    dynamic var registrationTabIndex = 0
    
    var registrationButtonEnabled: Bool {
        // this value observation will be affected by the registration tab index changes
        
        // unregister always enabled
        if registrationTabIndex == 1 {
            return true
        }
        
        if !nameTextField.stringValue.isEmpty {
            // remove spaces and dashes from the registration code
            let pref = codeTextField.stringValue.replacingOccurrences(of: "-", with: "").replacingOccurrences(of: " ", with: "")
            // enable register if there's an user name and a fitting code
            return pref.characters.count == 13
        }
        
        return false
    }
    
    var registrationButtonTitle: String {
        // this value observation will be affected by the registration tab index changes

        //  the title of the button depends on the registration tab index value
        return registrationTabIndex > 0 ? LocalizedString.unregister.string : LocalizedString.register.string
    }

    var registrationButtonTip: String {
        // this value observation will be affected by the registration tab index changes
        
        //  the tip of the button depends on the registration tab index value
        return registrationTabIndex > 0 ? LocalizedString.unregisterTip.string : LocalizedString.registerTip.string
    }
    
    override func controlTextDidChange(_ obj: Notification) {
        // user typed something in the code or name field, trigger the registrationButtonEnabled observing to update the interface
        willChangeValue(forKey: #keyPath(registrationButtonEnabled))
        didChangeValue(forKey: #keyPath(registrationButtonEnabled))
    }
    
    override func viewDidLoad() {
        // start with the appropriate pane
        registrationTabIndex = appDelegate.isCool ? 1 : 0
    }
    
    override func viewWillAppear() {
        // Make sure to get informed whenever the app registration status changes.
        appDelegate.addObserver(self, forKeyPath: Preferences.Key.isCool, options: [.new], context: &KVO_CONTEXT_IS_COOL_CHANGED)
    }
    
    override func viewWillDisappear() {
       //  remove the app registration observation.
       appDelegate.removeObserver(self, forKeyPath: Preferences.Key.isCool)
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        
        if context == &KVO_CONTEXT_IS_COOL_CHANGED,
            let newValue = change?[.newKey] as? Bool {
            registrationTabIndex = newValue ? 1 : 0
        }
        
    }
    
    @IBAction func buy(_ sender: NSButton) {
        appDelegate.openUrl(sender)
    }
    
    @IBAction func toggleCool(_ sender: NSButton) {
        if appDelegate.isCool {
            appDelegate.unCool(sender)
        } else {
            // app is not registered
            // set up a dictionary with the user input and ask the app delegate to register the app
            if !appDelegate.cool(with: [Registration.userName: nameTextField.stringValue,
                                        Registration.pref: codeTextField.stringValue]) {
                // registration failed, alert the user
                AlertManager.showAlert(for: .invalidCode, in: view.window)
            }
        }
    }

}
