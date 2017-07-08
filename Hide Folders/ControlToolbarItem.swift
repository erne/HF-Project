//
//  ControlToolbarItem.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 09-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

private let kIdentifier = "identifier"
private let klabel = "label"
private let kPaletteLabel = "paletteLabel"
private let kAction = "action"
private let kView = "view"

class ControlToolbarItem: NSToolbarItem {
    
    override var minSize: NSSize {
        get {
            if Int32(floor(NSAppKitVersionNumber)) >= NSAppKitVersionNumber10_12 {
                if let _ = view as? NSSegmentedControl {
                    // weirdest of bugs!
                    return NSMakeSize(77, 25)
                }
                return maxSize
            }
            return super.minSize
        }
        set {
            super.minSize = newValue
        }
    }
    
    var representedOject: Any? {
        get {
            return (view as? NSControl)?.cell?.representedObject
        }
        set {
            (view as? NSControl)?.cell?.representedObject = newValue
        }
    }
    
    convenience init(with description: [String: Any]) {
        self.init(itemIdentifier: description[kIdentifier] as? String ?? "")
        view = description[kView] as? NSView
        label = description[klabel] as? String ?? ""
        paletteLabel = description[kPaletteLabel] as? String ?? ""
        if let selectorString = description[kAction] as? String {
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
    
    override func validate() {
        
        var enabled = true
        
        if let action = action {
            // got an action, look for a target
            var target = self.target
            if target == nil {
                // no target set yet, try to guess it
                target = NSApp.target(forAction: action, to: nil, from: self) as AnyObject?
            }
            if target == nil {
                // still no target,
                enabled = false
            } else if let validateToolbarItem = target!.validateToolbarItem {
                enabled = validateToolbarItem(self)
            }
       }
        
        isEnabled = enabled
        
    }

}

class ToolbarSegmentedButton: NSSegmentedControl {
    
    override var frame: NSRect {
        get {
            // get ready in case next OS version fixes this bug
//            let info = ProcessInfo()
//            if info.operatingSystemVersion.minorVersion == 12 {
//                // dirty hack to correctly align toolbar segmented control in OS X Sierra
//                return super.frame.offsetBy(dx: 0.0, dy: -1.0)
//            }
            if #available(macOS 10.12, *) {
                // dirty hack to correctly align toolbar segmented control in OS X Sierra
                return super.frame.offsetBy(dx: 0.0, dy: -1.0)
            }
            return super.frame
        }
        set {
            super.frame = newValue
        }
    }
    
}
