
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
        static let checkedForLegacyData = "CheckedForLegacyData"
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
    
    static func registerDefaults() {
        let defaults = [Preferences.Key.checkedForLegacyData: false,
                        Preferences.Key.autoCheckForUpdates: false,
                        Preferences.Key.makeItemsVisibleAtLaunch: false,
                        Preferences.Key.makeItemsInvisibleAtQuit: false,
                        Preferences.Key.makeItemsVisibleAtDoubleClick: false] as [String : Any]
        
        UserDefaults.standard.register(defaults: defaults)
    }

    static var checkedForLegacyData: Bool {
        get { UserDefaults.standard.bool(forKey: Key.checkedForLegacyData) }
        set { UserDefaults.standard.set(newValue, forKey: Key.checkedForLegacyData) }
    }
    static var autoCheckForUpdates: Bool {
        get { UserDefaults.standard.bool(forKey: Key.autoCheckForUpdates) }
        set { UserDefaults.standard.set(newValue, forKey: Key.autoCheckForUpdates) }
    }
    static var makeItemsVisibleAtLaunch: Bool {
        get { UserDefaults.standard.bool(forKey: Key.makeItemsVisibleAtLaunch) }
        set { UserDefaults.standard.set(newValue, forKey: Key.makeItemsVisibleAtLaunch) }
    }
    static var makeItemsInvisibleAtQuit: Bool {
        get { UserDefaults.standard.bool(forKey: Key.makeItemsInvisibleAtQuit) }
        set {UserDefaults.standard.set(newValue, forKey: Key.makeItemsInvisibleAtQuit) }
    }
    static var makeItemsVisibleAtDoubleClick: Bool {
        get { UserDefaults.standard.bool(forKey: Key.makeItemsVisibleAtDoubleClick) }
        set {UserDefaults.standard.set(newValue, forKey: Key.makeItemsVisibleAtDoubleClick) }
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

class PreferencesController: ResizableTabViewController {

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
        
        // get saved selected tab setting
        guard let identifier = UserDefaults.standard.string(forKey: Preferences.Key.selectedPane) else { return }
        // force a tab change
        selectedTabViewItemIndex = 1
        // start with last selected pane
        selectTab(forIdentifier: identifier)
    }
    
    override func viewWillAppear() {
        // configure window
        if let window = view.window {
            // hide on deactivate
            window.hidesOnDeactivate = true
            // prevent window resizing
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
        // must localize labels here since appkit fails to do so :-/
        tabViewItem.label = NSLocalizedString(tabViewItem.label, comment: tabViewItem.label)
        // inject ourself as the represented object into the tab view controller
        tabViewItem.viewController?.representedObject = self
        // let super do its jobx
        super.addTabViewItem(tabViewItem)
    }
    
    /**
     Get the index of the tab from the passed tag enum.
     - parameter tag
     The enum identifying the wanted tab.
     - returns
     The index of the wanted tab.
     */
    func tabItemIndex(forTag tag: PaneTag) -> Int {
        return tabItemIndex(for: tag.paneIdentifier)
    }
    
    /**
     Select the tab from the passed tag enum.
     - parameter tag
     The enum identifying the wanted tab.
     */
    func selectTab(forTag tag: PaneTag) {
        selectedTabViewItemIndex = tabItemIndex(forTag: tag)
    }
    
    /**
     Select the tab from the passed identifier.
     - parameter identifier
     The identifier of the wanted tab.
     */
    func selectTab(forIdentifier identifier: String) {
        selectedTabViewItemIndex = tabItemIndex(for: identifier)
    }

    
}

// MARK: - Preferences tab view controllers

/**
 Common superclass for preferences tab view items.
 */
class PreferencesTabViewItemViewController: NSViewController {
    /**
     Our parent tab view controller.
     */
    var preferencesController: PreferencesController {
        guard let controller = representedObject as? PreferencesController else { fatalError("No valid Preferences Controller") }
        return controller
    }
    /**
     Keep the App delegate handy.
     */
    @objc var appDelegate: AppDelegate {
        return preferencesController.appDelegate
    }
}

// MARK: - General

/**
 General Tab.
 */
class GeneralViewController: PreferencesTabViewItemViewController {
    /**
     If the app is not registered display a message inviting the user to register and then disable the option.
     */
    @IBAction func makeVisibleAtLaunchAction(_ sender: NSButton) {
        if !appDelegate.isCool,
            sender.state == .on {
            AlertManager.showAlert(for: .proFeature(.makeVisibleItemsAtLaunch),
                                   in: view.window,
                                   completionHandler: Registration.proFeatureHandler)
            Preferences.makeItemsVisibleAtLaunch = false
//            UserDefaults.standard.set(false, forKey: Preferences.Key.makeItemsVisibleAtLaunch)
        }
    }
}

// MARK: - Version check

/**
 Version check tab.
 */
class VersionCheckViewController: PreferencesTabViewItemViewController {
    /** 
     Trigger progress indicator update.
     */
    @objc dynamic var checking = false
    /**
     Display check results.
     */
    @objc dynamic var updateDetails = ""
    /**
     Computed var returning the last check date stored in the user dafaults, properly formatted.
     */
    @objc dynamic var updateStatus: String {
        if let date = UserDefaults.standard.value(forKey: VersionCheck.Key.lastUpdatesCheck) as? Date {
            let dateString = DateFormatter.localizedString(from: date, dateStyle: .full, timeStyle: .short)
            return "\(Localizable.lastChecked.localizedString()): \(dateString)"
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
    
    @objc func versionCheckDidRun(_ notification: Notification) {
        
        // get the version dictionary
        guard let versionDictionary = notification.userInfo as? [String: Any] else { return }
        
        let details: String = {
            // look for an error object in it
            if let error = versionDictionary[VersionCheck.Key.error] as? NSError {
                let description = error.localizedDescription
                return "\(description) \(error.localizedFailureReason ?? "")"
            } else if let versionString = versionDictionary[VersionCheck.Key.latestVersion] as? String {
                // no error, a new version has been found
                return Localizable.newVersionAvailable(version: versionString).localizedString()
                
            }
            // defaults to empty string
            return ""
        }()

        // interface binded, perform on main queue
        DispatchQueue.main.async {
            // trigger status update
            self.willChangeValue(forKey: #keyPath(updateStatus))
            // trigger progress indicator update
            self.checking = false
            self.updateDetails = details
            self.didChangeValue(forKey: #keyPath(updateStatus))
        }
    }
    
    deinit {
        // remove observation of the version check notification
        NotificationCenter.default.removeObserver(self, name: VersionCheck.notification, object: nil)
    }
    
    // MARK: - actions
    
    @IBAction func checkVersion(_ sender: Any) {
        // trigger progress indicator update
        checking = true
        // call the app delegate to do the job
        appDelegate.checkVersion(sender)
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

    @IBOutlet weak var userNameLabel: NSTextField!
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
    
    /**
     Control the registration phase via this var.
     */
    @objc dynamic var registrationTabIndex = 0
    
    /**
     Control the enable state of Register button via this var, this value observation will be affected by the registration tab index changes.
     */
    @objc var registrationButtonEnabled: Bool {
        // unregister always enabled
        if registrationTabIndex == 1 {
            return true
        }
        
        if !nameTextField.stringValue.isEmpty {
            // remove spaces and dashes from the registration code
            let pref = codeTextField.stringValue.replacingOccurrences(of: "-", with: "").replacingOccurrences(of: " ", with: "")
            // enable register if there's an user name and a fitting code
            #if USE_PADDLE
                let enable = nameTextField.stringValue.isValidEmail() && pref.count == 40
            #else
                let enable = !nameTextField.stringValue.isEmpty && pref.count == 13
            #endif
            
            return enable
            
        }
        
        return false
    }
    
    /**
     Control the title of Register button via this var, this value observation will be affected by the registration tab index changes.
     */
    @objc var registrationButtonTitle: String {
        //  the title of the button depends on the registration tab index value
        return registrationTabIndex > 0 ? Localizable.unregister.localizedString() : Localizable.register.localizedString()
    }

    /**
     Control the tip of Register button via this var, this value observation will be affected by the registration tab index changes.
     */
    @objc var registrationButtonTip: String {
        //  the tip of the button depends on the registration tab index value
        return registrationTabIndex > 0 ? Localizable.unregisterTip.localizedString() : Localizable.registerTip.localizedString()
    }
    
//    func controlTextDidChange(_ obj: Notification) {
//        // user typed something in the code or name field, trigger the registrationButtonEnabled observing to update the interface
//        willChangeValue(forKey: #keyPath(registrationButtonEnabled))
//        didChangeValue(forKey: #keyPath(registrationButtonEnabled))
//    }
    
    override func viewDidLoad() {
        // start with the appropriate pane
        registrationTabIndex = appDelegate.isCool ? 1 : 0
        
        #if USE_PADDLE
            userNameLabel.stringValue = NSLocalizedString("Enter your email:", tableName: "Registration", comment: "Your email")
        #else
            userNameLabel.stringValue = NSLocalizedString("Enter your name:", tableName: "Registration", comment: "Your name")
        #endif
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
            // show appropriate registration phase
            registrationTabIndex = newValue ? 1 : 0
        }
        
    }
    
    /**
     Open the Altomac store page.
     */
    @IBAction func buy(_ sender: NSButton) {
        #if USE_PADDLE
            appDelegate.buyWithWindow(view.window)
        #else
            Link.openUrl(forTag: .secureOrderForm)
        #endif
    }
    
    /**
     If the app is registered, then unregister it, otherwise attempt to register it with the data entered by the user.
     */
    @IBAction func toggleCool(_ sender: NSButton) {
        if appDelegate.isCool {
            appDelegate.unCool(sender)
        } else {
            // app is not registered
            // set up a dictionary with the user input and ask the app delegate to register the app
            #if USE_PADDLE
                appDelegate.cool(with: [Registration.userName: nameTextField.stringValue,
                                        Registration.pref: codeTextField.stringValue],
                                 in: view.window)
            #else
                if !appDelegate.cool(with: [Registration.userName: nameTextField.stringValue,
                                            Registration.pref: codeTextField.stringValue]) {
                    // registration failed, alert the user
                    AlertManager.showAlert(for: .invalidCode, in: view.window)
                } else {
                    AlertManager.showAlert(message: NSLocalizedString("Activated", tableName: "Registration", comment: "Activated"),
                                           info: "\(NSLocalizedString("Thank you for registering", tableName: "Registration", comment: "Thank You Message")) \(Hide_Folders.appName).")
                }
            #endif
        }
    }

}

extension RegistrationViewController: NSTextFieldDelegate {
    
    func controlTextDidChange(_ obj: Notification) {
        // user typed something in the code or name field, trigger the registrationButtonEnabled observing to update the interface
        willChangeValue(forKey: #keyPath(registrationButtonEnabled))
        didChangeValue(forKey: #keyPath(registrationButtonEnabled))
    }

}
