//
//  AppDelegate.swift
//  Hide Folders
//
//  Created by Erne on 20-02-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa
import Paddle

/**
 Namespace for storyboard identifiers constants.
 */
struct StoryboardId {
    static let mainStoryboard = NSStoryboard.Name("Main")
    static let mainWindowController = NSStoryboard.SceneIdentifier("Main")
    static let sharewareReminderController = NSStoryboard.SceneIdentifier("SharewareReminderController")
    static let preferencesController = NSStoryboard.SceneIdentifier("PreferencesController")
    static let passwordViewController = NSStoryboard.SceneIdentifier("PasswordViewController")
    static let infoWindowController = NSStoryboard.SceneIdentifier("InfoWindowController")
    static let viewOptionsWindowController = NSStoryboard.SceneIdentifier("ViewOptionsWindowController")
    static let viewOptionsPopoverSegue = NSStoryboardSegue.Identifier("ViewOptionsPopoverSegue")
}

struct PaddleHelper {
    static let productName = "Hide Folders Pro"
    static let vendorName = "Altomac"
    static let vendorID = "29718"
    static let apiKey = "08cc242b39fbbf5f31a6cff7f84b635c"
    static let productID = "525210"

    static var productConfiguration: PADProductConfiguration {
        let configuration = PADProductConfiguration()
        configuration.productName = productName
        configuration.vendorName = vendorName
        configuration.trialText = "Thanks for downloading \(appName) Pro"
        configuration.currency = "USD"
        configuration.price = 24.95
        configuration.imagePath = Bundle.main.path(forResource: "AppIcon",
                                                          ofType: "png")
        return configuration
    }
    static var product: PADProduct? {
        return PADProduct(productID: productID,
                          productType: .product,
                          configuration: productConfiguration)
    }
}

/**
 The root class managing basic app functionalities.
 */
@NSApplicationMain

class AppDelegate: NSObject, NSApplicationDelegate {
    
    /**
     Nested type for security handling.
     */
    struct Security {
        /**
         The encryption key.
         */
        static let key: String = {
            var key = ""
            key += "H"
            key += "F"
            key += "#"
            key += "b"
            key += "y"
            key += "E"
            key += "r"
            key += "n"
            key += "e"
            return key
        }()
        
        /**
         Returns the passed data decrypted with RC4 algorythm using the passed key.
         - parameter data
         The data to be decrypted.
         - parameter key
         The key to be used for decryption.
         - returns
         The decrypted data.
         */
        static func decrypt(data: Data, key: String) -> Data {
            return Data(Rc4.decrypt(Rc4.byteArr(data), key: Rc4.byteArr(key)))
        }
        
        /**
         Returns the passed data encrypted with RC4 algorythm using the passed key.
         - parameter data
         The data to be encrypt.
         - parameter key
         The key to be used for encryption.
         - returns
         The encrypted data.
         */
        static func encrypt(data: Data, key: String) -> Data {
            return Data(Rc4.encrypt(Rc4.byteArr(data), key: Rc4.byteArr(key)))
        }
        
        /**
         Returns the passed data decripted with RC4 algorythm using the passed key as a string.
         - parameter data
         The data to be decrypted.
         - parameter key
         The key to be used for decryption.
         - returns
         The decrypted string.
         */
        static func decryptString(data: Data, key: String = key) -> String? {
            return String(data: decrypt(data: data, key: key), encoding: .utf8)
        }
        
        /**
         Returns the passed string encrypted with RC4 algorythm using the passed key as data.
         - parameter string
         The string to be encrypt.
         - parameter key
         The key to be used for encryption.
         - returns
         The encrypted data.
         */
        static func encryptString(string: String?, key: String = key) -> Data? {
            if let data = string?.data(using: .utf8) {
                return encrypt(data: data, key: key)
            }
            return nil
        }
        
    }
    
    /**
     Namespace for security preference type.
     */
    struct PreferenceType {
        static let security = "Security"
    }
    
    /**
     Namespace for security preference properties names.
     */
    struct PreferenceName {
        static let requirePassword = "RequirePassword"
        static let password = "Password"
    }
    
    /**
     Context to observe changes to the automatic version check setting.
     */
    private var kAutoCheckForUpdatesContext = 0
    
    /**
     Getter for the main window controller, will live for all the app lifetime.
     */
    private lazy var controller: WindowController = {
        let storyboard = NSStoryboard(name: StoryboardId.mainStoryboard, bundle: nil)
        let controller = storyboard.instantiateController(withIdentifier: StoryboardId.mainWindowController) as! WindowController
        // inject the core data manager
        controller.coreDataManager = self.coreDataManager
        return controller
    }()
    
    /**
     Getter for the preferences controller, will live for all the app lifetime.
     */
    lazy var preferencesWindowController: NSWindowController = {
        let storyboard = NSStoryboard(name: StoryboardId.mainStoryboard, bundle: nil)
        let preferencesController = storyboard.instantiateController(withIdentifier: StoryboardId.preferencesController) as! PreferencesController
        return NSWindowController(window: NSWindow(contentViewController: preferencesController))
    }()
    
    /**
     Getter for the sharewareReminder controller, will die as soon as dismissed.
     */
    var sharewareReminderController: SharewareReminderController {
        let storyboard = NSStoryboard(name: StoryboardId.mainStoryboard, bundle: nil)
        let controller = storyboard.instantiateController(withIdentifier: StoryboardId.sharewareReminderController) as! SharewareReminderController
        return controller
    }
    
    /**
     Getter for the password controller, will die as soon as dismissed.
     */
    var passwordController: PasswordViewController {
        let storyboard = NSStoryboard(name: StoryboardId.mainStoryboard, bundle: nil)
        let controller = storyboard.instantiateController(withIdentifier: StoryboardId.passwordViewController) as! PasswordViewController
        return controller
    }
    
    /**
     Are we cool?
     */
    @objc dynamic var isCool = false
    
    /**
     The application name.
     */
    @objc var appName: String {
        // get it from the global constants
        return Hide_Folders.appName
    }
    
    /**
     Who is our user?
     */
    @objc dynamic var userName = ""
    
    /**
     The hidden file holding registration info.
     */
    private var coolFileUrl: URL {
        return applicationDocumentsDirectory.appendingPathComponent(Registration.coolFileName)
    }
    
    private var paddleFileUrl: URL {
        return applicationSupportUrl.appendingPathComponent(appName).appendingPathComponent(Registration.paddleFileName)
    }
    
    /**
     A global version check object
     */
    static let versionCheck = HFVersionCheck()
    
    /**
     A timer for checking version automatically.
     */
    fileprivate var versionCheckTimer: Timer?
    
    // MARK: - Life cycle
    
    override init() {
        super.init()
        
        // register defaults
        Preferences.registerDefaults()

//        let defaults = [Preferences.Key.checkedForLegacyData: false,
//                        Preferences.Key.autoCheckForUpdates: false,
//                        Preferences.Key.makeItemsVisibleAtLaunch: false,
//                        Preferences.Key.makeItemsInvisibleAtQuit: false,
//                        Preferences.Key.makeItemsVisibleAtDoubleClick: false] as [String : Any]
//
//        UserDefaults.standard.register(defaults: Preferences.defaults)
        
        // register value transformers
        ValueTransformer.setValueTransformer(SizeToDoubleTransformer(), forName: NSValueTransformerName("SizeToDoubleTransformer"))
        ValueTransformer.setValueTransformer(PointToStringValueTransformer(), forName: NSValueTransformerName("PointToStringValueTransformer"))
        ValueTransformer.setValueTransformer(BoolToVisibleStringValueTransformer(), forName: NSValueTransformerName("BoolToVisibleStringValueTransformer"))
        ValueTransformer.setValueTransformer(ValueToPointTransformer(), forName: NSValueTransformerName("ValueToPointTransformer"))
        ValueTransformer.setValueTransformer(DataToDictionaryTransformer(), forName: NSValueTransformerName("DataToDictionaryTransformer"))

        
        // fancy class instantiation seems to be a swift 3.1 thing
        //        [SizeToDoubleTransformer.self,
        //        PointToStringValueTransformer.self,
        //        BoolToVisibleStringValueTransformer.self].forEach {
        //            if let className = $0.className().components(separatedBy: ".").last {
        //                ValueTransformer.setValueTransformer($0.init(), forName: NSValueTransformerName(className))
        //            }
        //        }
        
    }
    
    func applicationWillFinishLaunching(_ notification: Notification) {
        let defaults = UserDefaults.standard
 
        // first of all are we cool?
        isCool = checkPreferences(at: coolFileUrl)

//        #if USE_PADDLE
//            // Paddle implementation
//            let paddle = Paddle.sharedInstance()
//            paddle.setVendorId("29718")
//            paddle.setApiKey("08cc242b39fbbf5f31a6cff7f84b635c")
//            paddle.setProductId("525210")
//            // crack safeguard
//            paddle.shouldRemoveAmbiguousLicenses = true
//            paddle.delegate = self
//
//            paddle.setCustomProductHeading(NSLocalizedString("Upgrade to Hide Folders Pro", tableName: "Registration", comment: "Upgrade to Hide Folders Pro"))
//            paddle.setCustomProductTrialText(NSLocalizedString("Unlock Pro Features", tableName: "Registration", comment: "Unlock Pro Features"))
//
//            PaddleAnalyticsKit.disableTracking()
//        #endif
        
        // then check for legacy data, this could overwrite the isCool var
        //        defaults.set(false, forKey: Preferences.Key.checkedForLegacyData) // TEST!
        if !Preferences.checkedForLegacyData { //defaults.bool(forKey: Preferences.Key.checkedForLegacyData) {
            // this is a one time check so set the flag
            Preferences.checkedForLegacyData = true
//            defaults.set(true, forKey: Preferences.Key.checkedForLegacyData)
            // do the check, this could register the app with legacy user registration data
            checkForLegacyData()
        }
        
        if !isCool {
            // check if we're already registered with paddle
            // Paddle implementation
//            let productName = "Hide Folders Pro"
//            let vendorName = "Altomac"
//            let vendorID = "29718"
//            let apiKey = "08cc242b39fbbf5f31a6cff7f84b635c"
//            let productID = "525210"
//
//            let productConfiguration = PADProductConfiguration()
//            productConfiguration.productName = productName
//            productConfiguration.vendorName = vendorName
//            productConfiguration.trialText = "Thanks for downloading \(appName) Pro"
//            productConfiguration.currency = "USD"
//            productConfiguration.price = 24.95
//            productConfiguration.imagePath = Bundle.main.path(forResource: "AppIcon",
//                                                              ofType: "png")
//                "https://altomac.com/wp-content/uploads/2017/01/Hide_Folders-Icon90.png"
            
            _ = Paddle.sharedInstance(withVendorID: PaddleHelper.vendorID,
                                               apiKey: PaddleHelper.apiKey,
                                               productID: PaddleHelper.productID,
                                               configuration: PaddleHelper.productConfiguration,
                                               delegate: nil)
//            paddle.setVendorId("29718")
//            paddle.setApiKey("08cc242b39fbbf5f31a6cff7f84b635c")
//            paddle.setProductId("525210")
            // crack safeguard
//            paddle.shouldRemoveAmbiguousLicenses = true
//            paddle.delegate = self

            if let product = PaddleHelper.product,
               product.activated {
                self.userName = product.activationEmail ?? ""
                self.isCool = true
            } else {
                // still not cool, make sure to disable pro feature
                Preferences.makeItemsVisibleAtLaunch = false
//                defaults.set(false, forKey: Preferences.Key.makeItemsVisibleAtLaunch)
                // show the reminder
                showSharewareReminder()
            }

//            let checkoutOptions = PADCheckoutOptions()
//            checkoutOptions.title = NSLocalizedString("Upgrade to Hide Folders Pro", tableName: "Registration", comment: "Upgrade to Hide Folders Pro")
//            checkoutOptions.message = NSLocalizedString("Unlock Pro Features", tableName: "Registration", comment: "Unlock Pro Features")
            
            
//            paddle.setCustomProductHeading(NSLocalizedString("Upgrade to Hide Folders Pro", tableName: "Registration", comment: "Upgrade to Hide Folders Pro"))
//            paddle.setCustomProductTrialText(NSLocalizedString("Unlock Pro Features", tableName: "Registration", comment: "Unlock Pro Features"))
            
//            PaddleAnalyticsKit.disableTracking()
            
            
            
//            let productInfo = [kPADCurrentPrice: "24.95",
//                               kPADDevName: "Altomac",
//                               kPADCurrency: "USD",
//                               kPADImage: "https://altomac.com/wp-content/uploads/2017/01/Hide_Folders-Icon90.png",
//                               kPADProductName: appName,
//                               kPADTrialText: "Thanks for downloading \(appName) Pro",
//                               kPADProductImage: "HideFoldersIcon"
//            ]
            
//            paddle.startLicensingSilently(productInfo, timeTrial: false) //, with: nil)
//
//            if paddle.productActivated() {
//                self.userName = paddle.activatedEmail() ?? ""
//                self.isCool = true
//                paddle.verifyLicence { verified, error in
//                    if verified {
//                        print("Verified")
//                    } else {
//                        print("Not Verified")
//                    }
//                }
//            } else {
//                // still not cool, make sure to disable pro feature
//                defaults.set(false, forKey: Preferences.Key.makeItemsVisibleAtLaunch)
//            // show the reminder
//                showSharewareReminder()
//            }
        }
        
        // version check prefs
        
        if Preferences.autoCheckForUpdates { // defaults.bool(forKey: Preferences.Key.autoCheckForUpdates) {
            // set check timer
            setCheckTimer(true)
        }
        
        defaults.addObserver(self, forKeyPath: Preferences.Key.autoCheckForUpdates, options: .new, context: &kAutoCheckForUpdatesContext)
        
        // security prefs
        
        setupAndCheckPassword()
        
    }
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        // Time to show our main window
        controller.showWindow(nil)
    }
    
    func handleHideOnQuit() -> Bool {
        // handle hide on quit preference
        if Preferences.makeItemsInvisibleAtQuit,  //UserDefaults.standard.bool(forKey: Preferences.Key.makeItemsInvisibleAtQuit),
           // user wants to hide all items on quit
           let controller = self.controller.contentViewController as? ViewController {
            // extract only visible items
            let objects = controller.objects.compactMap { return $0.hidden ? nil : $0 }
            if !objects.isEmpty {
                // some work to do
                DispatchQueue.main.async {
                    // make sure any open rowaction gets closed
                    controller.listViewController.tableView.rowActionsVisible = false
                    // hide all items in the main thread
                    controller.setHidden(true, hideFolders: objects)
//                    // give it 1 second to update the UI, then save a & quit
//                    let delay = 1.0
//                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
//                        self.saveAndQuit(sender)
//                    }
                }
                // return here
                return true
            }
        }
        return false
    }
    
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        
        // Try to commit any change
        
        if !coreDataManager.commit() {
            // commit failed
            AlertManager.showAlert(for: .commitError)
            // cancel quit
            return .terminateCancel
        }
        
        // handle hide on quit preference
        if handleHideOnQuit() {
            // give it 1 second to update the UI, then save & quit
            let delay = 1.0
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                self.saveAndQuit(sender)
            }
        } else {
            // no delay needed, save & quit right away
            saveAndQuit(sender)
        }
        
//        if UserDefaults.standard.bool(forKey: Preferences.Key.makeItemsInvisibleAtQuit) {
//            // user wants to hide all items on quit
//            if let controller = self.controller.contentViewController as? ViewController {
//                // extract only visible items
//                let objects = controller.objects.compactMap { return $0.hidden ? nil : $0 }
//                if !objects.isEmpty {
//                    // some work to do
//                    DispatchQueue.main.async {
//                        // hide all items in the main thread
//                        controller.setHidden(true, hideFolders: objects)
//                        // give it 1 second to update the UI, then save a & quit
//                        let delay = 1.0
//                        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
//                            self.saveAndQuit(sender)
//                        }
//                    }
//                    // return here
//                    return .terminateLater
//                }
//            }
//        }
        
//        // no delay needed, save & quit right away
//        DispatchQueue.main.async {
//            self.saveAndQuit(sender)
//        }
        
        // give the app time to process the core data asynchronous save
        return .terminateLater
        
    }
    
    // MARK: - Observation
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if context == &kAutoCheckForUpdatesContext,
            let activate = change?[.newKey] as? Bool {
            // update the auto check settings
            setCheckTimer(activate)
        }
    }
    
    // MARK: - Actions
    
    @IBAction func showPreferences(_ sender: Any) {
        preferencesWindowController.showWindow(sender)
        if let tag = (sender as AnyObject).tag,
            let paneTag = PreferencesController.PaneTag(rawValue: tag),
            let controller = self.preferencesWindowController.contentViewController as? PreferencesController {
            controller.selectTab(forTag: paneTag)
        }
    }
    
    @IBAction func openUrl(_ sender: Any) {
        // the sender tag will determine which URL
        Link.openUrl(forTag: (sender as AnyObject).tag)
    }
    
    @IBAction func buy(_ sender: Any) {
        #if USE_PADDLE
            buyWithWindow(nil)
        #else
            openUrl(sender)
        #endif
    }
    
    /**
     Remove the registration info.
     */
    @IBAction func unCool(_ sender: Any) {
        unCool()
    }
    
    /**
     Check for updates.
     */
    @IBAction func checkVersion(_ sender: Any) {
        // time to go checking for a new version
        if let _ = sender as? NSMenuItem {
            // if called from the menu item, set ourself as the check delegate
            AppDelegate.versionCheck.delegate = self
        }
        // invoke the version check
        AppDelegate.versionCheck.checkVersion()
    }
    
    // MARK: - Security
    
    /**
     This is a computed var, will get and set its value using the Core Data DocumentPreference.
     
     When set it will also update the value of the passwordRequired stored var.
     
     It is managed by the updatePassword method and can't be set directly by others.
     */
    public private(set) var requirePassword: Bool {
        get {
            return DocumentPreference.bool(forType: PreferenceType.security,
                                           withName: PreferenceName.requirePassword,
                                           defaultValue: false,
                                           inManagedObjectContext: coreDataManager.preferencesContext)
        }
        set {
            DocumentPreference.setBool(newValue,
                                       forType: PreferenceType.security,
                                       withName: PreferenceName.requirePassword,
                                       inManagedObjectContext: coreDataManager.preferencesContext)
            // cache the value for faster access
            passwordRequired = newValue
            // save now
            coreDataManager.savePreferences()
        }
    }
    
    /**
     Do we require a password to access the app?
     
     This stored var will be used for bindings and cannot be set by others, it is mantained by the requirePassword var.
     */
    @objc public dynamic var passwordRequired = false
    
    /**
     The password protecting the document.
     */
    var password: String? {
        get {
            if let passwordData = DocumentPreference.data(forType: PreferenceType.security,
                                                          withName: PreferenceName.password,
                                                          defaultValue: nil,
                                                          inManagedObjectContext: coreDataManager.preferencesContext) {
                return Security.decryptString(data: passwordData)
            }
            return nil
        }
        set {
            DocumentPreference.setData(Security.encryptString(string: newValue),
                                       forType: PreferenceType.security,
                                       withName: PreferenceName.password,
                                       inManagedObjectContext: coreDataManager.preferencesContext)
            // save now
            coreDataManager.savePreferences()
        }
    }
    
    /**
     Use this var to store the eventually retrieved legacy password.
     */
    var legacyPassword: String?
    
    /**
     Use this to update the password settings.
     - parameter newPassword
     The new password string, disable the password check if the passed string is nil.
     */
    public func updatePassword(newPassword: String?) {
        // require password when not nil
        let value = (newPassword != nil)
        
        if value && !isCool {
            // must be registered to set the password
            requirePassword = false
            password = nil
        } else {
            password = newPassword
            requirePassword = value
        }
    }
    
    /**
     Set up password and request it if required.
     */
    private func setupAndCheckPassword() {
        passwordRequired = requirePassword
        
        if !passwordRequired && legacyPassword != nil {
            // if password required for legacy data set it here
            updatePassword(newPassword: legacyPassword)
            passwordRequired = true
        }
        
        if passwordRequired {
            if !isCool {
                // app not registered, disable password feature
                requirePassword = false
                password = nil
            } else if let password = password {
                // ask for the password
                let result = passwordController.askPassword(password)
                
                if result != NSApplication.ModalResponse.OK {
                    
                    if result == NSApplication.ModalResponse.stop {
                        // the user entered an incorrect password, notify him
                        AlertManager.showAlert(for: .incorrectPassword)
                    }
                    
                    // close the app
                    NSApp.terminate(nil)
                }
            }
        }
        
    }
    
    // MARK: - Core Data stack
    
    /**
     The class responsible to handle our core data stack.
     */
    lazy var coreDataManager: CoreDataManager = {
        return CoreDataManager()
    }()
    
    lazy var managedObjectContext: NSManagedObjectContext = {
        return self.coreDataManager.managedObjectContext
    }()
    
    func windowWillReturnUndoManager(window: NSWindow) -> UndoManager? {
        // Returns the NSUndoManager for the application. In this case, the manager returned is that of the managed object context for the application.
        return managedObjectContext.undoManager
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
    
    /**
     This private function will handle saving and quitting the app.
     */
    private func saveAndQuit(_ sender: NSApplication) {
        
        // start the save & terminate dance to allow for asynchronous core data saving
        coreDataManager.save { (error) in
            
            if let error = error {
                // don't use error info for now, just print in the console for reference
                print(error)
                
                DispatchQueue.main.async {
                    // run the alert on the main thread
                    let answer = AlertManager.runModalAlert(for: .saveError)
                    // tell the app how to behave
                    sender.reply(toApplicationShouldTerminate: (answer == .alertFirstButtonReturn))
                }
                
            } else {
                // all OK, let's quit
                DispatchQueue.main.async {
                    sender.reply(toApplicationShouldTerminate: true)
                }
            }
            
            
        }
        
    }
    
    // MARK: Registration
    
    private func unCool() {
        // remove registration info
        // update our properties
        isCool = false
        userName = ""
        // remove the registration file
        removePrefsInfo()
        // disable lock features
        requirePassword = false
        // disable make items visible at launch feature
        Preferences.makeItemsVisibleAtLaunch = false
//        UserDefaults.standard.set(false, forKey: Preferences.Key.makeItemsVisibleAtLaunch)

        if let product = PaddleHelper.product {
            product.deactivate(completion: nil)
        }
        
//        Paddle.sharedInstance().deactivateLicence() {_,_ in
//            // do nothing
//        }
    }
    
    /**
     Remove the registration file.
     */
    func removePrefsInfo() {
        // ignore error, if any
        try? FileManager().removeItem(at: coolFileUrl)
    }
    
    /**
     Attempt to register the app with the data in the passed dictionary.
     - parameter dictionary
     A [String: String] dictionary containing the registration info.
     - returns
     true on success.
     */
    func cool(with dictionary: [String: String]) -> Bool {
        if CheckPreferences.save(prefDictionary: dictionary, to: coolFileUrl) {
            isCool = true
            userName = dictionary[Registration.userName] ?? ""
            return true
        }
        return false
    }
    
    #if USE_PADDLE
    func cool(with dictionary: [String: String], in window: NSWindow?) {
        guard let license = dictionary[Registration.pref],
            let email = dictionary[Registration.userName] else { return }
        
        Paddle.sharedInstance().activateLicence(license, email: email) { (activated, error) in
            if !activated {
                // registration failed, alert the user
                AlertManager.showAlert(for: .invalidCode, in: window)
            }
        }
    }
    #endif
    
    /**
     verify validity of the registration file at the passed location.
     - parameter url
     The URL where the registration file is located.
     - returns
     true on success.
     */
    private func checkPreferences(at url: URL) -> Bool {
        
        if let name = CheckPreferences.check(at: url) {
            userName = name
            return true
        } else {
            userName = ""
            return false
        }
        
    }
    
}

// MARK: - Paddle delgate

#if USE_PADDLE
    extension AppDelegate: PaddleDelegate {
        
        // coupon: F62A63F7
        // reg: 85151525-FA87B611-8E85FAD8-6A4DE305-2823BAA5
        
        func failedAttemptsBeforeLicenceDestruction() -> Int32 {
            return 10
        }
        
        func licenceActivated() {
            // make sure to set these on main thread since they can have effect on the UI
            DispatchQueue.main.async {
                self.userName = Paddle.sharedInstance().activatedEmail() ?? ""
                self.isCool = true
                
                AlertManager.showAlert(message: NSLocalizedString("Activated", tableName: "Registration", comment: "Activated"),
                                       info: "\(NSLocalizedString("Thank you for registering", tableName: "Registration", comment: "Thank You Message")) \(self.appName).")
                
            }
        }
        
        func licenceDeactivated(_ deactivated: Bool, message deactivateMessage: String?, productId: String) {
            // do nothing, just override default deactivate implementation
            
            try? FileManager().removeItem(at: paddleFileUrl)

        }
        
        func buyWithWindow(_ window: NSWindow?) {
            let paddle = Paddle.sharedInstance()
            if let window = window {
                paddle.startPurchase(with: window, completionBlock: { (email, licenseCode, activate, checkoutData) in
                    if activate {
                        if let licenseCode = licenseCode {
                            self.cool(with: [Registration.pref: licenseCode,
                                             Registration.userName: email ?? ""],
                                      in: window)
                        } else {
                            paddle.showActivateLicence(with: window)
                        }
                    }
                })
            } else {
                paddle.startPurchase()
            }

        }

    }
#endif

// MARK: - Version Check

extension AppDelegate: VersionCheckDelegate {
    
    /**
     Activate or deactivate the automatic version check.
     - parameter activate
     true to activate, false to deactivate.
     */
    fileprivate func setCheckTimer(_ activate: Bool) {
        
        if activate {
            // set up a timer firing every minute
            versionCheckTimer = Timer.scheduledTimer(timeInterval: TimeInterval(60.0),
                                                     target: self,
                                                     selector: #selector(checkTimerAction),
                                                     userInfo: nil,
                                                     repeats: true)
            // optimize timer performance
            versionCheckTimer?.tolerance = 6
        } else {
            // stop the timer
            versionCheckTimer?.invalidate()
            versionCheckTimer = nil
        }
        
    }
    
    @objc private func checkTimerAction() {
        // check every week
        let checkInterval = TimeInterval(7*60*60*24)
        
        // init interval with checkInterval negative
        var interval = -checkInterval
        
        // get the last check date from user defaults
        if let lastCheck = UserDefaults.standard.value(forKey: Preferences.Key.lastUpdatesCheck) as? Date {
            // get the time interval elapsed, this will be negative
            interval = lastCheck.timeIntervalSinceNow
        }
        
        // algebric sum of intervals, will be 0 or negative when time is due
        interval += checkInterval
        if (interval <= 0) {
            // time is due
            checkVersion(self)
            // reset interval
            interval = checkInterval;
        }
        
        // set timer next fire date
        versionCheckTimer?.fireDate = Date(timeIntervalSinceNow: interval)
        
    }
    
    // MARK: - Version Check delegate
    
    func versionCheckCompleteNotification(_ notification: Notification) {
        // get the version dictionary
        guard let versionDictionary = notification.userInfo as? [String: Any] else { return }
        
        // look for an error object in it
        if let error = versionDictionary[VersionCheck.Key.error] as? NSError {
            // error found, display it in an alert
            // make sure to run alert on the main thread
            DispatchQueue.main.async {
                AlertManager.showAlert(for: .error(error))
            }
        }
        
        // job done, make sure to remove us as delegate of the kCheckVersion shared instance
        AppDelegate.versionCheck.delegate = nil
    }
}

// MARK: - Shareware

extension AppDelegate {
    func showSharewareReminder() {
        let result = sharewareReminderController.showWindow()
        
        switch result {
        case .alertFirstButtonReturn:
            // buy
            Link.openUrl(forTag: .secureOrderForm) //(forTag: Link.Tag.secureOrderForm.rawValue)
        case .alertThirdButtonReturn:
            // register
            DispatchQueue.main.async {
                self.showPreferences(self)
                if let controller = self.preferencesWindowController.contentViewController as? PreferencesController {
                    controller.selectTab(forIdentifier: PreferencesController.PaneIdentifier.registrationPane)
                }
            }
        default:
            // do nothing
            break
        }
        
    }
}

// MARK: - Legacy

extension AppDelegate {
    
    func checkForLegacyData() {
        // get user name
        if !isCool,
            let legacyUserName = LegacySupport.legacyUserName() {
            // legacy Aquatic registration detected, let's register the user with a default serial
            isCool = cool(with: [Registration.userName: legacyUserName,
                                 Registration.pref: Registration.defaultPrefs])
        }
        
        // get legacy data
        guard let legacyData = LegacySupport.legacyData() else { return }
        
        // first check if old HF was protected by a password
        if let password = legacyData[kPassword] as? String,
            !password.isEmpty {
            // Legacy HF was password protected, use it for updated app.
            // assume it is registered if older version before Aquating license is being updated
            if !isCool {
                isCool = cool(with: [Registration.userName: "",
                                     Registration.pref: Registration.defaultPrefs])
            }
            // print("Legacy password detected")
            legacyPassword = password
        }
        
        // dig the data
        guard let windowSet = legacyData[kWindowSet] as? DataDictionary,
            let objectsContainer = windowSet[kObjectsContainer] as? DataDictionary,
            let objects = objectsContainer[kObjects] as? [DataDictionary] else { return }
        
        // create and store an HF object for each one found in legacy data
        for object in objects {
            guard let reference = object[kReference] as? DataDictionary,
                let dragObject = reference[kDragObject] as? DataDictionary,
                let folderStatus = dragObject[kFolderStatus] as? DataDictionary,
                let aliasRecordData = folderStatus[kFolderAliasRecord] as? Data,
                let bookmarkRef = CFURLCreateBookmarkDataFromAliasRecord(kCFAllocatorDefault, aliasRecordData as CFData?)
                else { return }
            
            // get the bookmark as a Data object
            let bookmark = Data(referencing: bookmarkRef.takeRetainedValue())
            var stale = false
            
            // try to get an URL from that
            var url: URL?
            do {
                url = try URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale)
            } catch {
                // bookmark couldn't be resolved
                print("bookmark couldn't be resolved: \(error)")
                // try to build the url from path info
                if var path = folderStatus[kFolderPath] as? String,
                    let fileName = folderStatus[kFolderTitle] as? String,
                    let isDirectory = folderStatus[kFolderDirectory] as? Bool {
                    path = LegacySupport.convertLegacyPath("\(path):\(fileName)")
                    url = URL(fileURLWithPath: path, isDirectory: isDirectory)
                }
            }
            
            if let url = url {
                // got an URL
                do {
                    // try to create an HF object
                    let hideFolder = try HideFolder(with: url,
                                                    insertInto: coreDataManager.managedObjectContext,
                                                    validate: true,
                                                    preventDuplicates: true)  //(in: coreDataManager.managedObjectContext, with: url)
                    // try to restore its position
                    if let position = object[kPosition] as? DataDictionary,
                        let x = position[kLeft] as? Int,
                        let y = position[kTop] as? Int {
                        hideFolder.origin = NSMakePoint(CGFloat(x), CGFloat(y))
                    }
                    //                                return hideFolder
                } catch {
                    print("Failed to create Hide Folder object: \(error)")
                }
            }
            
        }
        
    }
    
}

struct LegacySupport {
    
    
    // MARK: Static functions
    
    static let shared = LegacySupport()
    
    /**
     Returns the name of the registered user, if any.
     */
    static func legacyUserName() -> String? {
        return shared.legacyUserName()
    }
    
    /**
     Returns a dictionary holding the data of the old HF application, if any.
     */
    static func legacyData() -> DataDictionary? {
        return shared.legacyData()
    }
    
    /**
     Returns a posix path from old Mac path with colons.
     */
    static func convertLegacyPath(_ path: String) -> String {
        var path = path
        if let index = path.range(of: "Users:")?.lowerBound {
            path = ":\(path[index..<path.endIndex])"
        }
        return path.swapping(string: ":", with: "/")
    }
    
    // MARK: functions
    
    /**
     Returns the file URL of the old HF application.
     */
    private var legacyAppFolder: URL {
        return applicationSupportUrl.appendingPathComponent("Altomac").appendingPathComponent("Hide Folders")
    }
    
    /**
     Returns the file URL of the old HF application.
     */
    private var legacyCoolFile: URL {
        return legacyAppFolder.appendingPathComponent("Reg.bin")
    }
    
    /**
     Returns the file URL of the old HF application.
     */
    private var legacyDataFile: URL {
        return legacyAppFolder.appendingPathComponent("Application Settings")
    }
    
    /**
     Returns the passed data decripted with RC4 algorythm using the passed key.
     */
    private func decrypt(data: Data, key: String) -> Data {
        return Data(Rc4.decrypt(Rc4.byteArr(data), key: Rc4.byteArr(key)))
    }
    
    /**
     Returns the passed data representing a RealBasic dictionary tweaked to be handled as a Cocoa pList.
     - parameter data
     The legacy xml data object.
     - returns
     Data converted in a format suitable to be handled by property list serialization or nil on failure.
     */
    private func data(fromLegacy data: Data) -> Data? {
        guard var xmlString = String(data: data, encoding: .utf8) else { return nil }
        
        // try to make the legacy xml compatible with property list serialization
        xmlString = xmlString.replacingOccurrences(of: "<xmldict version=\"1.1\">", with: "<plist version=\"1.0\">\n<dict>")
            .replacingOccurrences(of: "</xmldict>", with: "</dict>\n</plist>")
            .replacingOccurrences(of: "<color>", with: "<string>")
            .replacingOccurrences(of: "</color>", with: "</string>")
            .replacingOccurrences(of: "<date>", with: "<string>")
            .replacingOccurrences(of: "</date>", with: "</string>")
            .replacingOccurrences(of: "<file>", with: "<data>")
            .replacingOccurrences(of: "</file>", with: "</data>")
            .replacingOccurrences(of: "<real>", with: "<string>")
            .replacingOccurrences(of: "</real>", with: "</string>").replacingOccurrences(of: "<null/>", with: "<false/>")
        
        return xmlString.data(using: .utf8)
    }
    
    /**
     Returns a Swift dictionary from the passed data representing a RealBasic dictionary.
     - parameter data
     The legacy xml data object.
     - returns
     A DataDictionary object or nil on failure.
     */
    private func dictionary(fromLegacy data: Data) -> DataDictionary? {
        guard let xmlData = self.data(fromLegacy: data) else { return nil }
        
        do {
            return try PropertyListSerialization.propertyList(from: xmlData, options: .mutableContainers, format: nil) as? DataDictionary
        } catch {
            print("can't get dictionary from legacy data: \(error)")
            return nil
        }
    }
    
    /**
     Returns the name of the registered user, if any.
     */
    func legacyUserName() -> String? {
        do {
            // the registration file uses standard xml format, just read into it
            let data = try Data(contentsOf: legacyCoolFile)
            if let coolDictionary = try PropertyListSerialization.propertyList(from: data, options: .mutableContainers, format: nil) as? DataDictionary {
                return coolDictionary["Name"] as? String ?? ""
            }
            return nil
        } catch {
            print("can't get user name from legacy data: \(error)")
            return nil
        }
    }
    
    /**
     Returns a dictionary holding the data of the old HF application, if any.
     */
    func legacyData() -> DataDictionary? {
        do {
            // legacy data is encrypted, frist decrypt them
            let data = decrypt(data: try Data(contentsOf: legacyDataFile), key: "HideFolder")
            // the convert them to a proper swift dictionary
            return dictionary(fromLegacy: data)
        } catch {
            print("can't get legacy data: \(error)")
            return nil
        }
    }
}

