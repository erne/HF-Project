//
//  HideFoldersController.swift
//  Hide Folders
//
//  Created by Erne on 22-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

protocol HideFoldersControllerDelegate: class {
    func hideFoldersController(_ controller: HideFoldersController, didFetch objects: Any)
}

class HideFoldersController: NSArrayController {
    
    weak var delegate: HideFoldersControllerDelegate?
    
    override var content: Any? {
        didSet {
            rearrangeObjects()
        }
    }
    
//    required init?(coder: NSCoder) {
//        super.init(coder: coder)
//        print("init array controller")
//    }
//    
//    override func awakeFromNib() {
//        super.awakeFromNib()
//        print("awakening array controller")
//    }

    override var selection: Any {
        let selection = super.selection as AnyObject
        if selection.value(forKey: "name") as AnyObject === NSMultipleValuesMarker {
            let selectionCount = selectedObjects.count
            let itemsString = NSLocalizedString("items", comment: "items")
            let selectedString = NSLocalizedString("selected", comment: "selected")

            let d = ["listIcon": NSImage(named: NSImageNameMultipleDocuments) as Any,
                     "name": "\(selectionCount) \(itemsString) \(selectedString)",
                     "hidden": selection.value(forKey: "hidden") as Any] as [String: Any]

            return d
        }
        return selection
    }
    
    override func fetch(with fetchRequest: NSFetchRequest<NSFetchRequestResult>?, merge: Bool) throws {
        try super.fetch(with: fetchRequest, merge: merge)
        
//        DispatchQueue.main.async {
        let delay = 1.0  // try one second delay
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            self.delegate?.hideFoldersController(self, didFetch: self.arrangedObjects)
        }
    }
    
    
    // MARK: Utility functions
    
    // try to make this on a thread
//    func addUrls(_ urls: [URL],
//                 at location: NSPoint,
//                 with completionHandler: (([HideFolder]) -> Void)? = nil,
//                 errorHandler: (([SecretFolderError]) -> Void)? = nil) { // -> Bool {
//        
//        guard let managedObjectContext = managedObjectContext else { return } // false }
//        let privateContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
//        privateContext.parent = managedObjectContext
//        
//        var zIndex = (content as! [Any]).count
//
//        let queue = DispatchQueue(label: "com.hidefolders.addQueue")
//        queue.async {
//            
//            var hideFolders = [HideFolder]()
//            var errors = [SecretFolderError]()
//            
//            if let appDelegate = NSApp.delegate as? AppDelegate {
//                if !appDelegate.isCool {
//                    // check demo limits
//                }
//            }
//            
//            var location = location
//            for url in urls {
//                do {
//                    let hideFolder = try HideFolder(in: privateContext, with: url)
//                    hideFolder.origin = location
//                    hideFolder.zIndex = zIndex
//                    // offset the location
//                    location = location.applying(CGAffineTransform(translationX: 20.0, y: 20.0))
//                    // increment zIndex
//                    zIndex += 1
//                    hideFolders.append(hideFolder)
//                } catch {
//                    if let error = error as? SecretFolderError {
//                        errors.append(error)
//                    }
//                }
//            }
//            
//            if !errors.isEmpty {
//                // handle errors
//                if let handler = errorHandler {
//                    handler(errors)
//                }
//            }
//            
//            if !hideFolders.isEmpty {
//                // got some HideFolder objects in the array
//                do {
//                    try privateContext.save()
//                    
//                    DispatchQueue.main.async {
//                        
//                        // set an appropriate name for the undo
//                        managedObjectContext.undoManager?.setActionName(NSLocalizedString("Add", comment: "Add Undo Action Name"))
//                        
//                        // just rearrange our objects to refresh the display
//                        self.rearrangeObjects()
//                        
//                        if let handler = completionHandler {
//                            // execute the handler, if any
//                            handler(hideFolders)
//                        }
//
//                    }
//                    
//                } catch {
//                    print("can't save added folders")
//                }
//                
//            }
//
//        }
//
//        
////        return !hideFolders.isEmpty
//        
//    }
    
}
