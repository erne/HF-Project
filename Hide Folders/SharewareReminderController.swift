//
//  SharewareReminderController.swift
//  Hide Folders
//
//  Created by Erne on 09-06-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 The controller for shareware reminder.
 */
class SharewareReminderController: NSViewController {

    /**
     Display the Sahreware Remainder view in a modal window and return the pushed button as an Int.
     NSAlertFirstButtonReturn = buy
     NSAlertSecondButtonReturn = cancel
     NSAlertThirdButtonReturn = register
     */
    func showWindow() -> Int {
        // use a modal window
        let window = NSWindow(contentViewController: self)
        window.title = ""
        window.styleMask = [.titled]
        
        let result = NSApp.runModal(for: window)
        
        dismiss(nil)
        
        return result
        
    }
    
    @IBAction func buyAction(_ sender: NSButton) {
        // NSAlertFirstButtonReturn = buy
        NSApp.stopModal(withCode: NSAlertFirstButtonReturn)
    }
    
    @IBAction func cancelAction(_ sender: NSButton) {
        // NSAlertSecondButtonReturn = cancel
        NSApp.stopModal(withCode: NSAlertSecondButtonReturn)
    }
    
    @IBAction func registerAction(_ sender: NSButton) {
        // NSAlertThirdButtonReturn = register
        NSApp.stopModal(withCode: NSAlertThirdButtonReturn)
    }
}
