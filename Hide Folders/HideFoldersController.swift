//
//  HideFoldersController.swift
//  Hide Folders
//
//  Created by Erne on 22-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 A protocol for a delegate of our controller.
 */
protocol HideFoldersControllerDelegate: AnyObject {
    /**
     Notify the delgate that the controller has fetched objects.
     - parameter controller
     The fetching controller.
     - parameter objects
     The fetched objects.
     */
    func hideFoldersController(_ controller: HideFoldersController, didFetch objects: Any)
}

/**
 The controller for our objects array.
 */
class HideFoldersController: NSArrayController {
    
    /**
     The delgate of the controller.
     */
    weak var delegate: HideFoldersControllerDelegate?
    
    override var content: Any? {
        didSet {
            // make sure our objects get properly arranged.
            rearrangeObjects()
        }
    }

    override var selection: Any {
        let selection = super.selection as AnyObject
        // tweak selection to return proper custom object for multiple selection
        if selection.value(forKey: HideFolder.Key.name) as AnyObject === NSMultipleValuesMarker {
            let selectionCount = selectedObjects.count
            let itemsString = Pluralizable.item.countedLocalizedString(count: selectionCount, lowercased: true)
            let selectedString = Pluralizable.selected.countedLocalizedString(count: selectionCount, lowercased: true)

            return [HideFolder.Key.listIcon: NSImage(named: NSImage.multipleDocumentsName) as Any,
                     HideFolder.Key.name: "\(selectionCount) \(itemsString) \(selectedString)",
                     HideFolder.Key.hidden: selection.value(forKey: HideFolder.Key.hidden) as Any] as [String: Any]

        }
        return selection
    }
    
    override func fetch(with fetchRequest: NSFetchRequest<NSFetchRequestResult>?, merge: Bool) throws {
        try super.fetch(with: fetchRequest, merge: merge)
        
        let delay = 1.0  // try one second delay
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            // notify the delegate that objects have been fetched
            self.delegate?.hideFoldersController(self, didFetch: self.arrangedObjects)
        }
    }
    
}
