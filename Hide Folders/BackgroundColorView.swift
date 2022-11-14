//
//  BackgroundColorView.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 13-12-20.
//  Copyright © 2020 Altomac. All rights reserved.
//

import Cocoa

@IBDesignable

class BackgroundColorView: NSView {

    @IBInspectable var backgroundColor: NSColor?
    
    init(frame: NSRect, backgroundColor: NSColor?) {
        super.init(frame: frame)
        self.backgroundColor = backgroundColor
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        // Drawing code here.
        if let color = backgroundColor {
            color.setFill()
            NSBezierPath.fill(dirtyRect)
        }
    }
    
}
