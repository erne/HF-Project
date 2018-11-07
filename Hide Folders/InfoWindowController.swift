//
//  InfoWindowController.swift
//  Hide Folders
//
//  Created by Erne on 30-05-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 The controller for info panel.
 */
class InfoWindowController: NSWindowController {
    
    override func windowDidLoad() {
        super.windowDidLoad()
    
        // Implement this method to handle any initialization after your window controller's window has been loaded from its nib file.
        windowFrameAutosaveName = NSWindow.FrameAutosaveName(rawValue: "InfoWindow")
    }

}
