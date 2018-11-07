//
//  ControlToolbarItem.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 09-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 Custom toolbar item containing a control.
 */
class ControlToolbarItem: NSToolbarItem {
    
    /**
     Control description in a dictionary.
     */
    typealias Description = [String: Any]
    
    /**
     Name space for description keys.
     */
    struct Key {
        static let identifier = "identifier"
        static let label = "label"
        static let paletteLabel = "paletteLabel"
        static let action = "action"
        static let view = "view"
    }
    
    /**
     Access the contained control's represented object.
     */
    var representedOject: Any? {
        get {
            return (view as? NSControl)?.cell?.representedObject
        }
        set {
            (view as? NSControl)?.cell?.representedObject = newValue
        }
    }
    
    /**
     Create an item from a description dictionary
     */
    convenience init(with description: Description) {
        self.init(itemIdentifier: description[Key.identifier] as? NSToolbarItem.Identifier ?? NSToolbarItem.Identifier(rawValue: ""))
        view = description[Key.view] as? NSView
        label = description[Key.label] as? String ?? ""
        paletteLabel = description[Key.paletteLabel] as? String ?? ""
        if let selectorString = description[Key.action] as? String {
            action = Selector(selectorString)
        }
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        
        if menuFormRepresentation?.target !== self {
            // already got our menu, move on
            return
        }
        
        setMenu()
        
    }
    
    /**
     Create our own menu representation.
     */
    private func setMenu() {
        // create our own menu representation
        let menuItem = NSMenuItem(title: label,
                                  action: action,
                                  keyEquivalent: "")
        
        // get our control
        if let control = view as? NSControl {
            if let subMenu = control.menu {
                // use the menu attached to the control
                menuItem.submenu = subMenu
            } else {
                // just set a target
                menuItem.target = target
            }
        }
        
        menuFormRepresentation = menuItem
        
    }
    
    /**
     Toolbar items containing controls won't validate on their own, try to do it ourselves.
     */
    override func validate() {
        
        isEnabled = {
            // no action? return true
            guard let action = action else { return true }
            // no target? return false
            guard let target = (self.target ?? NSApp.target(forAction: action, to: nil, from: self) as AnyObject?) else { return false }
            // return target validation, if any
            return target.validateToolbarItem?(self) ?? false
        }()

    }

}
