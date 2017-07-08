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
            return NSLocalizedString("Password Protection", tableName: "Registration", comment: "Password Protection")
        case .unlimitedItems:
            return NSLocalizedString("Hide an Unlimited Number of Items", tableName: "Registration", comment: "Hide an Unlimited Number of Items")
        case .makeVisibleItemsAtLaunch:
            return NSLocalizedString("Make Visible All Items At Launch", tableName: "Registration", comment: "Make Visible All Items At Launch")
        }
    }

    var info: String {
        switch self {
        case .passwordProtection,
             .makeVisibleItemsAtLaunch:
            return String.localizedStringWithFormat(NSLocalizedString("This feature is available in %@ Pro. To purchase it or to learn more, click on the “Upgrade” button.", tableName: "Registration", comment: "Add this feature message"), appName)
        case .unlimitedItems:
            return String.localizedStringWithFormat(NSLocalizedString("With the standard version of %@ you can add up to 10 items at a time. You can remove this limitation by upgrading to %@ Pro.", tableName: "Registration", comment: "Hide an Unlimited Number of Items feature message"), appName, appName)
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
            switch self {
            case let .error(error):
                return error.localizedDescription
            case .commitError:
                return NSLocalizedString("Unable to commit changes.", comment: "Unable to commit changes")
            case .saveError:
                return NSLocalizedString("Could not save changes while quitting. Quit anyway?", comment: "Quit without saves error question message")
            case .incorrectPassword:
                return NSLocalizedString("Sorry, the password you entered is incorrect.", comment: "Incorrect password")
            case .invalidCode:
                return NSLocalizedString("Registration code is invalid.", tableName: "Registration", comment: "Invalid code")
            case let .removingUnresolvedHidden(objects):  //(_, unresolvedHiddenCount):
                let count = objects.count
                let countString = Pluralizable.following.countedLocalizedString(count: count)
                let itemString = Pluralizable.item.countedLocalizedString(count: count, lowercased: true)
                let isHiddenString = "\(Pluralizable.isVerb.countedLocalizedString(count: count, lowercased: true)) \(Action.hide.countedLocalizedString(count: count, lowercased: true))"
                let availableString = Pluralizable.available.countedLocalizedString(count: count, lowercased: true)
                let itString = Pluralizable.it.countedLocalizedString(count: count, lowercased: true)
                
                let message = String.localizedStringWithFormat(NSLocalizedString("%@ %@ %@ but not currently %@. Remove %@ anyway?", comment: "<These> <items> <isHidden> but not <available>. Remove it?"), countString, itemString, isHiddenString, availableString, itString)
                
                return message

//                let allUnresolved = (hiddenCount == unresolvedHiddenCount)
//                if allUnresolved {
//                    return NSLocalizedString("All the items you're about to remove are hidden but not available.", comment: "Removing Unresolved Hidden")
//                } else {
//                    return NSLocalizedString("Some of the items you're about to remove are hidden but not available.", comment: "Removing Some Unresolved Hidden")
//                }
//            case .removingSomeUnresolvedHidden:
//                return NSLocalizedString("Some of the items you're about to remove are hidden but not available.", comment: "Removing Some Unresolved Hidden")
            case .removingHidden:  //(allHidden):
                return NSLocalizedString("Hidden items can't be removed.", comment: "Hidden Items Can't Be Removed")
//                if allHidden {
//                    return NSLocalizedString("Hidden items can't be removed.", comment: "Hidden Items Can't Be Removed")
//                } else {
//                    return NSLocalizedString("Some of the selected items are hidden and could not be removed.", comment: "Some Hidden Items Could Not Be Removed")
//                }
            case let .proFeature(feature):
                return feature.message
           }
        }
        
        /**
         Get a proper alert description for the issue.
         */
       var info: String {
            switch self {
            case let .error(error):
                return error.localizedFailureReason ?? ""
            case .commitError:
                return NSLocalizedString("Quit canceled, try again later.", comment: "Quit canceled")
            case .saveError:
                return NSLocalizedString("Quitting now will lose any changes you have made since the last successful save.", comment: "Quit without saves error question info");
            case .incorrectPassword:
                return NSLocalizedString("The application will now quit.", comment: "The application will now quit")
            case .invalidCode:
                return NSLocalizedString("Check that it is typed exactly as the one that was sent to you in the registration confirmation email.", tableName: "Registration", comment: "Check code typing")
            case let .removingUnresolvedHidden(objects):
                return AlertManager.composeDescription(with: objects.map { SecretFolder.ItemError.unresolvedHiddenGuard(itemName: $0.name, volumeName: $0.availableVolumeName) })
//            case .removingSomeUnresolvedHidden:
//                return NSLocalizedString("How do you want to proceed?", comment: "How do you want to proceed?")
            case .removingHidden:
                return NSLocalizedString("Make them visible and try again.", comment: "Make them visible and try again")
            case let .proFeature(feature):
                return feature.info
           }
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
                return [NSLocalizedString("Quit Anyway", comment: "Quit anyway button title"),
                NSLocalizedString("Cancel", comment: "Cancel Button")]
            case .removingUnresolvedHidden:
                return ["OK",
                        NSLocalizedString("Cancel", comment: "Cancel Button")]
//             case .removingSomeUnresolvedHidden:
//                return [NSLocalizedString("Remove All", comment: "Remove All"),
//                        NSLocalizedString("Remove Visible", comment: "Remove Visible"),
//                        NSLocalizedString("Cancel", comment: "Cancel Button")]
            case .proFeature:
                return [NSLocalizedString("Upgrade", tableName: "Registration", comment: "Upgrade Button"),
                        NSLocalizedString("Cancel", comment: "Cancel Button")]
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
                              buttons: [String] = []) -> NSModalResponse {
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
                          completionHandler: ((NSModalResponse) -> Void)? = nil) {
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
    @discardableResult static func runModalAlert(for issue: Issue) -> NSModalResponse {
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
                          completionHandler: ((NSModalResponse) -> Void)? = nil) {
        showAlert(message: issue.message,
                  info: issue.info,
                  buttons: issue.buttons,
                  in: window,
                  delegate: delegate,
                  completionHandler: completionHandler)
    }
    
    /**
     Compose the message for a failed action.
     - parameter action
     The action that failed.
     - parameter count
     The number of items involved in the failure.
     - returns
     A formatted localized string to be used as a message for the user.
     */
    static func composeFailedActionMessage(with action: Action, count: Int) -> String {
        let countString = Pluralizable.following.countedLocalizedString(count: count)
        let itemString = Pluralizable.item.countedLocalizedString(count: count, lowercased: true)
        let couldString = Pluralizable.could.countedLocalizedString(count: count, lowercased: true)
        let actionString = action.countedLocalizedString(count: count, lowercased: true)
        
        let message = String.localizedStringWithFormat(NSLocalizedString("%@ %@ %@ not be %@.", comment: "<These> <items> <could> not be <action>"), countString, itemString, couldString, actionString)
        
        return message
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
            return "\n\n\(NSLocalizedString("If you need support, please click on the question mark button.", comment: "If you need support, please click on the question mark button."))"
        }()
        
        return "\(errors.map { mergeErrorDescription($0) }.joined(separator: ";\n\n")).\n\(teaser)"
    }

}

