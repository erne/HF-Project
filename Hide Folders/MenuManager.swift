
//
//  MenuManager.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 04-06-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

// MARK: - Menus

/**
 A manager for our Menu system, relieves much of the burden usually laid upon view controllers.
 */
struct MenuManager {
    
    /**
     enum representing actions whose display depends on some count. Their value is a selector string.
     */
    enum CountedAction: String {
        case openSelection = "openSelection:"
        case revealSelection = "revealSelection:"
        case hideSelection = "hideSelection:"
        case showSelection = "showSelection:"
        case hideClicked = "hideClicked:"
        case showClicked = "showClicked:"
        case deleteSelection = "deleteSelection:"
        case cleanUp = "cleanUp:"
        
        var action: Action {
            switch self {
            case .openSelection :
                return Action.open
            case .revealSelection:
                return Action.reveal
            case .hideSelection,
                 .hideClicked:
                return Action.hide
            case .showSelection,
                 .showClicked:
                return Action.show
            case .deleteSelection:
                return Action.remove
            case .cleanUp:
                return Action.cleanUp
            }
        }
            
        func countedLocalizedString(count: Int, lowercased: Bool = false) -> String {
            switch self {
            case .cleanUp:
                var title = action.localizedString()
                if count > 0 {
                    title = "\(title) \(Localizable.selection.localizedString(lowercased: lowercased))"
                }
                return title

            default:
                let actionString = action.localizedString() // action always titlecase
                // others are lowercased as appropriate
                let selectedString: String = {
                    switch self {
                    case .hideClicked,
                         .showClicked:
                        return Pluralizable.this.countedLocalizedString(count: count, lowercased: lowercased)
                    default:
                        return Pluralizable.selected.countedLocalizedString(count: count, lowercased: lowercased)
                    }
                }()
                let itemString = Pluralizable.item.countedLocalizedString(count: count, lowercased: lowercased)
                return String.localizedStringWithFormat(NSLocalizedString("%1@ %2@ %3@", comment: "<Action> <Selected> <Items>"), actionString, selectedString, itemString)
            }
        }
        
    }
    
    /**
     enum representing actions whose display depends on some bool. Their value is a selector string.
     */
    enum FlaggedAction: String {
        case toggleInfoWindow = "toggleInfoWIndow:"
    }
    
    /**
     Compute an appropriate name for a counted action.
     - parameter action
     The counted action to represent.
     - parameter count
     The count affecting the menu action representation.
     */
    static func name(forCountedAction action: CountedAction, count: Int) -> String {
        // italian wants lower case
        let lowercased = (Locale.current.identifier.hasPrefix("it") ? true : false)
        return action.countedLocalizedString(count: count, lowercased: lowercased)
    }
    
    /**
     Compute an appropriate name for a flagged action.
     - parameter action
     The counted action to represent.
     - parameter flag
     The flag affecting the menu action representation.
     */
    static func name(forFlaggedAction action: FlaggedAction, flag: Bool) -> String {
        switch action {
        case .toggleInfoWindow:
            return flag ?
                NSLocalizedString("Show Info", comment: "Show Info") :
                NSLocalizedString("Hide Info", comment: "Hide Info")
        }
    }
    
    /**
     Validate a menu for a counted action and set its title.
     - parameter action
     The counted action to represent.
     - parameter count
     The count affecting the menu action representation.
     */
    static func validateMenuItem(_ menuItem: NSMenuItem, forCountedAction action: Selector, count: Int, forceAllow: Bool? = nil) -> Bool {
        let allowed = forceAllow ?? (count > 0)
        if !allowed, menuItem.tag == -5 {  // tag for contextual menu
            menuItem.isHidden = true
        } else {
            menuItem.isHidden = false
            if let countedAction = CountedAction(rawValue: action.description) {
                menuItem.title = name(forCountedAction: countedAction,
                                      count: count)
            }
        }
        return allowed
        
    }
    
    /**
     Validate a menu for a flagged action and set its title.
     - parameter action
     The counted action to represent.
     - parameter flag
     The flag affecting the menu action representation.
     */
    static func validateMenuItem(_ menuItem: NSMenuItem, forFlaggedAction action: Selector, flag: Bool) -> Bool {
        if let flaggedAction = FlaggedAction(rawValue: action.description) {
            menuItem.title = name(forFlaggedAction: flaggedAction, flag: flag)
        }
        return true
    }

}
