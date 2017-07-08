//
//  VersionCheckWindowController.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 11-06-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 Protocol for a SFVersionCheckWindowController delegate.
 */
protocol VersionCheckWindowControllerDelegate: AnyObject {

    /**
     Required var get the version dictionary from the delegate.
     */
    var versionDictionary: [String: Any] { get }

    /**
     Required method to tell the delegate that update download has been requested by the user.
     */
    func downloadUpdate()

    /**
     Required method to tell the delegate that the user wants to disable automatic version check.
     */
//    func disableVersionCheck()

}

class VersionCheckWindowController: NSWindowController {

    @IBOutlet weak var titleLabel: NSTextField!
    @IBOutlet weak var detailsLabel: NSTextField!
    @IBOutlet weak var messageTextField: NSTextField!
    @IBOutlet weak var checkButton: NSButton!

    weak var delegate: VersionCheckWindowControllerDelegate?

    private var kAutoCheckForUpdatesContext = 0
    
    override var windowNibName: String? {
        return "VersionCheckWindow"
    }

    override func windowDidLoad() {
        super.windowDidLoad()
        // Do window setup here.
        // get the automatic version check preference
        let defaults = UserDefaults.standard
        let autoCheckEnabled = defaults.bool(forKey: Preferences.Key.autoCheckForUpdates)
        if !autoCheckEnabled {
            // set the appropriate title and tip for the check button
            checkButton.title = NSLocalizedString("Enable Checking", tableName: "Registration", comment: "Enable Version Checking")
            checkButton.toolTip = NSLocalizedString("Enable automatic check for updates", tableName: "Registration", comment: "Enable automatic check tooltip")
        }
        
        // observe the automatic version check preference
        defaults.addObserver(self,
                             forKeyPath: Preferences.Key.autoCheckForUpdates,
                             options: .new,
                             context: &kAutoCheckForUpdatesContext)

        // setup the interface
        titleLabel.stringValue = delegate?.versionDictionary[VersionCheck.Key.titleText] as? String ?? ""
        
        guard let lastAppVersionString = delegate?.versionDictionary[VersionCheck.Key.latestVersion] as? String,
            let appVersionString = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
                return
        }
        
        detailsLabel.stringValue = String.localizedStringWithFormat(NSLocalizedString("New version is %@, you have %@.", tableName: "Registration", comment: "New version description"), lastAppVersionString, appVersionString)

        messageTextField.stringValue = delegate?.versionDictionary[VersionCheck.Key.infoText] as? String ?? ""
        

    }
    
    deinit {
        // remove observer
        UserDefaults.standard.removeObserver(self, forKeyPath: Preferences.Key.autoCheckForUpdates)
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if context == &kAutoCheckForUpdatesContext {
            // automatic version check preference changed, set the check button title and tip as appropriate
            guard let autoCheckEnabled = change?[.newKey] as? Bool else { return }
            
            if autoCheckEnabled {
                checkButton.title = NSLocalizedString("Disable Checking", tableName: "Registration", comment: "Disable Version Checking")
                checkButton.toolTip = NSLocalizedString("Disable automatic check for updates", tableName: "Registration", comment: "Disable automatic check tooltip")
            } else {
                checkButton.title = NSLocalizedString("Enable Checking", tableName: "Registration", comment: "Enable Version Checking")
                checkButton.toolTip = NSLocalizedString("Enable automatic check for updates", tableName: "Registration", comment: "Enable automatic check tooltip")
            }
        }
    }
    
    @IBAction func toggleVersionCheck(_ sender: NSButton) {
        let defaults = UserDefaults.standard
        let autoCheckEnabled = defaults.bool(forKey: Preferences.Key.autoCheckForUpdates)
        UserDefaults.standard.set(!autoCheckEnabled, forKey: Preferences.Key.autoCheckForUpdates)
    }
    
    @IBAction func laterAction(_ sender: NSButton) {
        close()
    }
    
    @IBAction func downloadAction(_ sender: NSButton) {
        delegate?.downloadUpdate()
        close()
    }
    
}

class HFVersionCheck: VersionCheck {
    
    lazy var versionCheckWindowController: VersionCheckWindowController = {
        let windowController = VersionCheckWindowController()
        windowController.delegate = self
        return windowController
    }()
    
    override func updateAvailable() {
        DispatchQueue.main.async {
            self.versionCheckWindowController.showWindow(self)
        }
    }
    
}

extension HFVersionCheck: VersionCheckWindowControllerDelegate {

//    func windowControllerWillCloseWindow(_ windowController: NSWindowController) {
//        versionCheckWindowController = nil
//    }
    
    func downloadUpdate() {
        guard let urlString = versionDictionary[Key.downloadUrl] as? String,
            let url = URL(string: urlString) else { return }
        
        NSWorkspace.shared().open(url)
    }
    
//    func disableVersionCheck() {
//        
//    }

}
