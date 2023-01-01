//
//  WindowController.swift
//  Hide Folders
//
//  Created by Erne on 25-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa


/**
 The controller of the view options window,not used currently.
 */
class ViewOptionsWindowController: NSWindowController {
    
    override func windowDidLoad() {
        // set here a name for saving the window frame.
        windowFrameAutosaveName = NSWindow.FrameAutosaveName("ViewOptionsWindow")
    }
    
}

/**
 The controller of our main window.
 */
class WindowController: NSWindowController, NSWindowDelegate {
    
    /**
     Namespace for toolbar items identifiers.
     */
    struct ToolbarIdentifier {
        static let actionMenu = NSToolbarItem.Identifier(rawValue: "com.altomac.actionToolbarMenu")
        static let viewSegmentedControl = NSToolbarItem.Identifier(rawValue: "com.altomac.viewToolbarSegmentedControl")
        static let viewOptionsButton = NSToolbarItem.Identifier(rawValue: "com.altomac.viewOptionsToolbarButton")
        static let hideButton = NSToolbarItem.Identifier(rawValue: "com.altomac.hideToolbarButton")
        static let showButton = NSToolbarItem.Identifier(rawValue: "com.altomac.showToolbarButton")
        static let passwordCheckButton = NSToolbarItem.Identifier(rawValue: "com.altomac.passwordToolbarCheckButton")
    }
    
    /**
     Namespace for segue identifiers.
     */
    struct SegueIdentifier {
        static let viewOptionsPopoverSegue = NSStoryboardSegue.Identifier("ViewOptionsPopoverSegue")
    }

    /**
     Keep the app delegate handy.
     */
    var appDelegate: AppDelegate {
        return NSApp.delegate as! AppDelegate
    }
    
    /**
     Our model manager.
     */
    var coreDataManager: CoreDataManager! {
        didSet {
            // propagate the core data manager
            contentViewController?.representedObject = coreDataManager
        }
    }
    
    /**
     A proxy observer object to keep an eye on the view options popover.
     */
    private var viewOptionsPopoverObserver: AnyObject?
    /**
     Keep track of opened status of the view options popover.
     */
    private var viewOptionsPopoverOpened = false
    
    override func windowDidLoad() {
        // set up the window
        window!.title = appName
        window!.isMovableByWindowBackground = true
        window!.titleVisibility = .hidden
        
        // set up the view options popover observer.
        viewOptionsPopoverObserver = NotificationCenter.default.addObserver(forName: NSPopover.didCloseNotification, object: nil, queue: nil) { notification in
            if let _ = (notification.object as? NSPopover)?.contentViewController as? ViewOptionsController {
                self.viewOptionsPopoverOpened = false
            }
        }
        
    }
    
    deinit {
        // remove the view options popover observation.
        guard let observer = viewOptionsPopoverObserver else { return }
        NotificationCenter.default.removeObserver(observer)
    }
    
    override func prepare(for segue: NSStoryboardSegue, sender: Any?) {
        guard let identifier = segue.identifier else { return }
        
        switch identifier {
        case StoryboardId.viewOptionsPopoverSegue:
            // set the popover opened flag
            viewOptionsPopoverOpened = true
            
            // make sure to get appropriate casts
            guard let optionsTabViewController = segue.destinationController as? NSTabViewController,
                let viewController = contentViewController as? ViewController else { return }
            
            // set up the popover
            optionsTabViewController.selectedTabViewItemIndex = viewController.selectedTabViewItemIndex
            optionsTabViewController.representedObject = viewController
            
        default:
            break
//            print("unknown segue \(identifier)")
        }
    }
    
    override func shouldPerformSegue(withIdentifier identifier: NSStoryboardSegue.Identifier, sender: Any?) -> Bool {
        switch identifier {
        case StoryboardId.viewOptionsPopoverSegue:
            // only one instance of the popover should be open
            return !viewOptionsPopoverOpened
        default:
//            print("unknown segue \(identifier)")
            return false
        }
    }
    
    // MARK: Menu
    
//    override func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
//        if menuItem.action == #selector(toggleViewOptions) {
//            if let _ = viewOptionsWindowController {
//                menuItem.title = NSLocalizedString("Hide View Options", comment: "Hide View Options")
//            } else {
//                menuItem.title = NSLocalizedString("Show View Options", comment: "Show View Options")
//            }
//            return true
//        }
//        return super.validateMenuItem(menuItem)
//    }
    
    // MARK: Actions
    
    // MARK: Window delegate
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        NSApp.windows.filter { $0 != sender }
            .forEach { $0.close() }
        if let delegate = NSApp.delegate as? AppDelegate,
           delegate.handleHideOnQuit() {
            // give it 1 second to update the UI, then save a & quit
            let delay = 1.0
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                self.close()
            }
            return false
        }
        
        return true
        
//        let delay = 0.1
//        DispatchQueue.global().asyncAfter(deadline: .now() + delay) {
//            // scheduled on a global queue instead of main to avoid a deadlock conflict with managed object context performing save
//            // why this happens is still a mistery to me.
//            NSApp.terminate(nil)
//        }
//        return false
    }
    
    func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? {
        return coreDataManager.managedObjectContext.undoManager
    }
    
}
