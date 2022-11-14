//
//  InfoViewController.swift
//  Hide Folders
//
//  Created by Erne on 30-05-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

class InfoViewController: NSViewController {
    
    // REALLY NOT NEEDED, ALL WIRED BY BINDINGS! //
    
//    private var hideFoldersControllerSelectionContext = 0

//    override class func keyPathsForValuesAffectingValue(forKey key: String) -> Set<String> {
//        var set = super.keyPathsForValuesAffectingValue(forKey: key)
//        
//        // build a predicate that will check if the passed key is one of the registration related UI objects
//        let predicate = NSPredicate(format: "SELF IN %@", ["icon",
//                                                           "name"])
//        if predicate.evaluate(with: key) {
//            // key passed the predicate test, link it to the represented object selection
//            set.insert("representedObject.selectedObjects")
//        }
//        
//        return set
//    }
    
//    override var representedObject: Any?
//        {
//        didSet {
//            if let controller = controller {
//                controller.addObserver(self, forKeyPath: "selectedObjects", options: .new, context: &hideFoldersControllerSelectionContext)
//            }
//        }
//    }
    
//    var viewController: ViewController? {
//        return representedObject as? ViewController
//    }

//    var controller: HideFoldersController? {
//        return representedObject as? HideFoldersController
//    }
    
//    var icon: NSImage? {
//        guard let selectedObjects = controller?.selectedObjects as? [HideFolder] else { return nil }
//        
//        switch selectedObjects.count {
//        case 0:
//            return nil
//        case 1:
//            return selectedObjects[0].listIcon
//        default:
//            return NSImage(named: NSImageNameMultipleDocuments)
//        }
//
//    }
    
//    var name: String {
//        guard let selectedObjects = controller?.selectedObjects as? [HideFolder] else { return "no selection" }
//
//        switch selectedObjects.count {
//        case 1:
//            return selectedObjects[0].name
//        default:
//            let selectionCount = selectedObjects.count
//            let itemsString = selectionCount == 0 ?
//                NSLocalizedString("item", comment: "item") :
//                NSLocalizedString("items", comment: "items")
//            let selectedString = NSLocalizedString("selected", comment: "selected")
//            
//            if selectionCount == 0 {
//                let noString = NSLocalizedString("no", comment: "no")
//                return "\(noString) \(itemsString) \(selectedString)"
//            } else {
//                return "\(selectionCount) \(itemsString) \(selectedString)"
//            }
//        }
//
//    }
    
//    var status: String {
//        guard let selectedObjects = controller?.selectedObjects as? [HideFolder] else { return "" }
//        
//        switch selectedObjects.count {
//        case 0:
//            return ""
//        case 1:
//            return BoolToVisibleStringValueTransformer().transformedValue(selectedObjects[0].hidden) as! String
//        default:
//            return NSLocalizedString("mixed state", comment: "mixed state")
//        }
//        
//    }
   
//    var info: NSAttributedString? {
//        guard let selectedObjects = controller?.selectedObjects as? [HideFolder] else { return nil }
//
//        switch selectedObjects.count {
//        case 1:
//            return selectedObjects[0].infoString
//        default:
//            return nil
//        }
//        
//    }
    
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        // Do view setup here.
//    }
    
//    deinit {
//        controller?.removeObserver(self, forKeyPath: "selectedObjects")
//    }
    
//    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
//        if context == &hideFoldersControllerSelectionContext {
//            // trigger observation since can't make keyPathsForValuesAffectingValue to work :-(
//            willChangeValue(forKey: "icon")
//            didChangeValue(forKey: "icon")
//            willChangeValue(forKey: "name")
//            didChangeValue(forKey: "name")
//            willChangeValue(forKey: "status")
//            didChangeValue(forKey: "status")
//            willChangeValue(forKey: "info")
//            didChangeValue(forKey: "info")
//        }
//    }
}
