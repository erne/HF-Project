//
//  AlertManager.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 04-06-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

/**
 enum representing pro features, currently we got three of them:
 
 passwordProtection
 
 unlimitedItems
 
 makeVisibleItemsAtLaunch
 
 */
enum Feature {
    case passwordProtection
    case unlimitedItems
    case makeVisibleItemsAtLaunch
    
    var message: String {
        switch self {
        case .passwordProtection:
            return Localizable.passwordProtection.localizedString()
        case .unlimitedItems:
            return Localizable.unlimitedItems.localizedString()
        case .makeVisibleItemsAtLaunch:
            return Localizable.makeVisibleItemsAtLaunch.localizedString()
        }
    }

    var info: String {
        switch self {
        case .passwordProtection,
             .makeVisibleItemsAtLaunch:
            return Localizable.proFeature.localizedString()
        case .unlimitedItems:
            return Localizable.unlimitedItemsInfo.localizedString()
        }
    }
    
}

/**
 A manager for Alert messages, relieves much of the burden usually laid upon view controllers.
 */
struct AlertManager {
    
    /**
     enum to represent several issues that need to be reported to the user.
     */
    enum Issue {
        case error (NSError)
        case commitError
        case saveError
        case incorrectPassword
        case invalidCode
        case removingUnresolvedHidden ([HideFolder]) //(hiddenCount: Int, unresolvedHiddenCount: Int)
//        case removingSomeUnresolvedHidden (hiddenCount: Int, unresolvedHiddenCount: Int)
        case removingHidden (allHidden: Bool)
        case proFeature (Feature)
        
        /**
         Get a proper alert message for the issue.
         */
        var message: String {
            return Localizable.issueMessage(self).localizedString()
        }
        
        /**
         Get a proper alert description for the issue.
         */
        var info: String {
            return Localizable.issueInfo(self).localizedString()
        }

        /**
         Get a proper array of buttons to manage the alert.
         */
        var buttons: [String] {
            switch self {
            case .error,
                 .commitError,
                 .incorrectPassword,
                 .invalidCode,
                 .removingHidden:
                return []
            case .saveError:
                return [Localizable.quitAnyway.localizedString(),
                Localizable.cancel.localizedString()]
            case .removingUnresolvedHidden:
                return [Localizable.ok.localizedString(),
                        Localizable.cancel.localizedString()]
            case .proFeature:
                return [Localizable.upgrade.localizedString(),
                        Localizable.cancel.localizedString()]
           }
        }

    }
    
    /**
     Method to display the alert in a modal window.
     - parameter message
     The message to display in the alert.
     - parameter info
     The info string to display in the alert.
     - parameter buttons
     An array of strings to be used as button titles.
     */
    @discardableResult static func runModalAlert(message: String,
                              info: String,
                              buttons: [String] = []) -> NSApplication.ModalResponse {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = info
        for button in buttons {
            alert.addButton(withTitle: button)
        }
        return alert.runModal()
    }
    
    /**
     Method to display the alert as sheet in the passed window if any or on a modal window otherwise.
     - parameter message
     The message to display in the alert.
     - parameter info
     The info string to display in the alert.
     - parameter buttons
     An array of strings to be used as button titles.
     - parameter window
     Optional window, if not nil the alert will be displayed as a sheet over it.
     - parameter delegate
     An optional delegate. When not nil an help button will be displayed expecting to be handled by it.
     - parameter completionHandler
     Optional completion handler called passing a modal response to represent the button pressed by the user to dismiss the alert.
     */
    static func showAlert(message: String,
                          info: String,
                          buttons: [String] = [],
                          in window: NSWindow? = nil,
                          delegate: NSAlertDelegate? = nil,
                          completionHandler: ((NSApplication.ModalResponse) -> Void)? = nil) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = info
        if let delegate = delegate {
            // assign the delegate to the alert
            alert.delegate = delegate
            // display the help button to be handled by the delegate
            alert.showsHelp = true
        }
        for button in buttons {
            alert.addButton(withTitle: button)
        }
        
        if let window = window {
            alert.beginSheetModal(for: window, completionHandler: completionHandler)
        } else {
            let response = alert.runModal()
            completionHandler?(response)
        }
    }

    /**
     Display an alert in a modal window appropriate for the passed issue.
     - parameter issue
     The issue requiring the user attention.
     */
    @discardableResult static func runModalAlert(for issue: Issue) -> NSApplication.ModalResponse {
        return runModalAlert(message: issue.message, info: issue.info, buttons: issue.buttons)
    }
    
    /**
     Display an alert as sheet in the passed window if any or on a modal window otherwise appropriate for the passed issue.
     - parameter issue
     The issue requiring the user attention.
     - parameter window
     Optional window, if not nil the alert will be displayed as a sheet over it.
     - parameter completionHandler
     Optional completion handler called passing a modal response to represent the button pressed by the user to dismiss the alert.
     */
   static func showAlert(for issue: Issue,
                          in window: NSWindow? = nil,
                          delegate: NSAlertDelegate? = nil,
                          completionHandler: ((NSApplication.ModalResponse) -> Void)? = nil) {
        showAlert(message: issue.message,
                  info: issue.info,
                  buttons: issue.buttons,
                  in: window,
                  delegate: delegate,
                  completionHandler: completionHandler)
    }    
    
    /**
     Compose the description for a failed action.
     - parameter errors
     An array of errors occured while performing the action.
     - parameter helpTeaser
     Optional flag to display an invitation to click on the help button.
     - returns
     A formatted localized string to be used as a description of the error for the user.
     */
    static func composeDescription(with errors: [SecretFolder.ItemError], helpTeaser: Bool = false) -> String {
        guard !errors.isEmpty else { return "" }
        
        func mergeErrorDescription(_ error: SecretFolder.ItemError) -> String {
            var description = error.localizedDescription
            if let suggestion = error.localizedRecoverySuggestion {
                description += ", \(suggestion)"
            }
            return description
        }
        
        let teaser: String = {
            guard helpTeaser else { return "" }
            return "\n\n\(Localizable.teaser.localizedString())"
        }()
        
        return "\(errors.map { mergeErrorDescription($0) }.joined(separator: ";\n\n")).\n\(teaser)"
    }

}

