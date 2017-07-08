//
//  WindowController.swift
//  Hide Folders
//
//  Created by Erne on 25-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa


class ViewOptionsWindowController: NSWindowController {
    
    override func windowDidLoad() {
        windowFrameAutosaveName = "ViewOptionsWindow"
    }
    
}


class WindowController: NSWindowController, NSWindowDelegate {
//    @IBOutlet var hideFoldersController: TableAndCollectionArrayController!
//    var closing = false
    
    struct ToolbarIdentifier {
        static let actionMenu = "com.altomac.actionToolbarMenu"
        static let viewSegmentedControl = "com.altomac.viewToolbarSegmentedControl"
        static let viewOptionsButton = "com.altomac.viewOptionsToolbarButton"
        static let hideButton = "com.altomac.hideToolbarButton"
        static let showButton = "com.altomac.showToolbarButton"
        static let passwordCheckButton = "com.altomac.passwordToolbarCheckButton"
    }
    
    struct SegueIdentifier {
        static let viewOptionsPopoverSegue = "ViewOptionsPopoverSegue"
    }
    
    
    var appDelegate: AppDelegate {
        return NSApp.delegate as! AppDelegate
    }
    
    var coreDataManager: CoreDataManager! {
        didSet {
            // propagate the core data manager
            contentViewController?.representedObject = coreDataManager
        }
    }
    
//    let managedObjectContext = (NSApp.delegate as! AppDelegate).managedObjectContext
    
    private var viewOptionsPopoverObserver: AnyObject?
    private var viewOptionsPopoverOpened = false
    
    override func windowDidLoad() {
        window!.title = appName
        window!.isMovableByWindowBackground = true
        window!.titleVisibility = .hidden
        
        viewOptionsPopoverObserver = NotificationCenter.default.addObserver(forName: .NSPopoverDidClose, object: nil, queue: nil) { notification in
            if let _ = (notification.object as? NSPopover)?.contentViewController as? ViewOptionsController {
                self.viewOptionsPopoverOpened = false
            }
        }
    }
    
    deinit {
        guard let observer = viewOptionsPopoverObserver else { return }
        NotificationCenter.default.removeObserver(observer)
    }
    
    override func prepare(for segue: NSStoryboardSegue, sender: Any?) {
        guard let identifier = segue.identifier else { return }
        
        switch identifier {
        case SegueIdentifier.viewOptionsPopoverSegue:
            viewOptionsPopoverOpened = true
            if let optionsTabViewController = segue.destinationController as? NSTabViewController,
            let viewController = contentViewController as? ViewController {
                optionsTabViewController.selectedTabViewItemIndex = viewController.selectedTabViewItemIndex
                optionsTabViewController.representedObject = viewController
            }
//        case viewOptionsSegue:
//            viewOptionsWindowController = segue.destinationController as? NSWindowController
        default:
            print("unknown segue \(identifier)")
        }
    }
    
    override func shouldPerformSegue(withIdentifier identifier: String, sender: Any?) -> Bool {
        switch identifier {
        case SegueIdentifier.viewOptionsPopoverSegue:
            return !viewOptionsPopoverOpened
        default:
            print("unknown segue \(identifier)")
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
    func windowShouldClose(_ sender: Any) -> Bool {
        let delay = 0.1
        DispatchQueue.global().asyncAfter(deadline: .now() + delay) {
            // scheduled on a global queue instead of main to avoid a deadlock conflict with managed object context performing save 
            // why this happens is still a mistery to me.
            NSApp.terminate(nil)
        }
        return false
    }

    func windowWillClose(_ notification: Notification) {
        print("will close")
    }
    
    func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? {
        return coreDataManager.managedObjectContext.undoManager
    }
    
//    func windowWillMove(_ notification: Notification) {
//        print("moving \(notification)")
//    }
//    
//    func windowDidMove(_ notification: Notification) {
//        print("moved \(notification)")
//
//    }
//    
//    func windowWillResize(_ sender: NSWindow, to frameSize: NSSize) -> NSSize {
//        print("resize to \(frameSize)")
//        return frameSize
//    }
    
}
