//
//  ResizableTabViewController.swift
//  Hide Folders
//
//  Created by Erne on 30-10-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

class ResizableTabViewController: NSTabViewController {

    var widthConstraint: NSLayoutConstraint?
    var heightConstraint: NSLayoutConstraint?
    var tabSize = [String: NSSize]()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        func constraint(item: NSView, attribute: NSLayoutConstraint.Attribute, constant: CGFloat) -> NSLayoutConstraint {
            return NSLayoutConstraint(item: item,
                                      attribute: attribute,
                                      relatedBy: .equal,
                                      toItem: nil,
                                      attribute: .notAnAttribute,
                                      multiplier: 1.0,
                                      constant: constant)
        }
        
        // Do any additional setup after loading the view.
        if widthConstraint == nil {
            widthConstraint = constraint(item: view, attribute: .width, constant: view.bounds.width)
            widthConstraint!.isActive = true
        }
        if heightConstraint == nil {
            heightConstraint = constraint(item: view, attribute: .height, constant: view.bounds.height)
            heightConstraint!.isActive = true
        }
    }
    
    override var representedObject: Any? {
        didSet {
            // Update the view, if already loaded.
        }
    }
    
    override func addTabViewItem(_ tabViewItem: NSTabViewItem) {
        super.addTabViewItem(tabViewItem)
        
        // rely on identifier to mantain a dictionary of tab sizes
        if let view = tabViewItem.view,
            let identifier = tabViewItem.identifier as? String {
            tabSize[identifier] = NSSize(width: view.bounds.width, height: view.bounds.height)
        }
        
    }
    
    override func tabView(_ tabView: NSTabView, willSelect tabViewItem: NSTabViewItem?) {
        // rely on identifier to retrieve tab size from a dictionary
        if let identifier = tabViewItem?.identifier as? String,
            let size = tabSize[identifier] {
            NSAnimationContext.beginGrouping()
            widthConstraint?.animator().constant = size.width
            heightConstraint?.animator().constant = size.height
            NSAnimationContext.endGrouping()
        }
    }

}
