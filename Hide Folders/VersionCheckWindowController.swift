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

/**
 Display version check results in a window.
 */
class VersionCheckWindowController: NSWindowController {

    /**
     Hook to the title label.
     */
    @IBOutlet weak var titleLabel: NSTextField!
    /**
     Hook to the details label.
     */
    @IBOutlet weak var detailsLabel: NSTextField!
    /**
     Hook to the message field.
     */
    @IBOutlet weak var messageTextField: NSTextField!
    /**
     Hook to the set auto check button.
     */
    @IBOutlet weak var checkButton: NSButton!

    /**
     The delegate that is in charge to provide data and execute appropriate action.
     */
    weak var delegate: VersionCheckWindowControllerDelegate?

    /**
     Context to observe auto check settings.
     */
    private var kAutoCheckForUpdatesContext = 0
    
    override var windowNibName: NSNib.Name? {
        return NSNib.Name("VersionCheckWindow")
    }

    override func windowDidLoad() {
        super.windowDidLoad()
        // Do window setup here.
        // get the automatic version check preference
        let defaults = UserDefaults.standard
        let autoCheckEnabled = Preferences.autoCheckForUpdates  //defaults.bool(forKey: Preferences.Key.autoCheckForUpdates)
        setupCheckButton(autoCheckEnabled)
        
        // observe the automatic version check preference
        defaults.addObserver(self,
                             forKeyPath: Preferences.Key.autoCheckForUpdates,
                             options: .new,
                             context: &kAutoCheckForUpdatesContext)

        // setup the interface
        titleLabel.stringValue = delegate?.versionDictionary[VersionCheck.Key.titleText] as? String ?? ""
        
        guard let newVersion = delegate?.versionDictionary[VersionCheck.Key.latestVersion] as? String,
            let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
                return
        }
        
        detailsLabel.stringValue = Localizable.newVersionDescription(newVersion: newVersion, currentVersion: currentVersion).localizedString()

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
            
            setupCheckButton(autoCheckEnabled)

        }
    }
    
    /**
     Set the appropriate title for the check button.
     - parameter autoCheckEnabled
     The current auto check setting.
     */
    private func setupCheckButton(_ autoCheckEnabled: Bool) {
        if autoCheckEnabled {
            checkButton.title = Localizable.disableCheck.localizedString()
            checkButton.toolTip = Localizable.disableCheckTip.localizedString()
        } else {
            checkButton.title = Localizable.enableCheck.localizedString()
            checkButton.toolTip = Localizable.enableCheckTip.localizedString()
        }
    }
    
    // MARK: - actions
    
    @IBAction func toggleVersionCheck(_ sender: NSButton) {
        Preferences.autoCheckForUpdates = !Preferences.autoCheckForUpdates
//        let defaults = UserDefaults.standard
//        let autoCheckEnabled = defaults.bool(forKey: Preferences.Key.autoCheckForUpdates)
//        UserDefaults.standard.set(!autoCheckEnabled, forKey: Preferences.Key.autoCheckForUpdates)
    }
    
    @IBAction func laterAction(_ sender: NSButton) {
        close()
    }
    
    @IBAction func downloadAction(_ sender: NSButton) {
        delegate?.downloadUpdate()
        close()
    }
    
}

/**
 Our custom version check.
 */
class HFVersionCheck: VersionCheck {
    
    /**
     The controller of the window to display version check results.
     */
    lazy var versionCheckWindowController: VersionCheckWindowController = {
        let windowController = VersionCheckWindowController()
        windowController.delegate = self
        return windowController
    }()
    
    override func updateAvailable() {
        DispatchQueue.main.async {
            // display check results
            self.versionCheckWindowController.showWindow(self)
        }
    }
    
}

extension HFVersionCheck: VersionCheckWindowControllerDelegate {
    
    func downloadUpdate() {
        guard let urlString = versionDictionary[Key.downloadUrl] as? String,
            let url = URL(string: urlString) else { return }
        
        NSWorkspace.shared.open(url)
    }
    
}
