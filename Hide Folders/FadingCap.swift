//
//  FadingCap.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 18-06-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 Gradient filled view to fade content of a superview.
 */
class FadingCap: NSView {

    /**
     If true the view fades out from top to bottom, else fades in. 
     */
    @IBInspectable var bottomCap: Bool = false
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // Drawing code here.
        NSGraphicsContext.saveGraphicsState()
        
        // build the gradient
        let backgroundColor = NSColor.textBackgroundColor
        let capGradient = NSGradient(starting: backgroundColor.withAlphaComponent(bottomCap ? 1.0 : 0.0) ,
                                     ending: backgroundColor.withAlphaComponent(bottomCap ? 0.0 : 1.0))

        //        let capGradient = NSGradient(starting: NSColor.white.withAlphaComponent(bottomCap ? 1.0 : 0.0) ,
//                                     ending: NSColor.white.withAlphaComponent(bottomCap ? 0.0 : 1.0))
        
        // apply it to the view
        capGradient?.draw(in: bounds, angle: 90.0)
        
        NSGraphicsContext.restoreGraphicsState()
    }
    
}
