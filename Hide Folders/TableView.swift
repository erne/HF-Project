//
//  TableView.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 10-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

//@objc protocol TableViewDelegate: NSTableViewDelegate {
//    @objc optional
//    func deleteSelectionInTableView(_: TableView)
//}

@objc protocol DeleteDelegate: AnyObject {
    @discardableResult func handleDelete() -> Bool
}

protocol KeydownDeleteHandler {
    var deleteDelegate: DeleteDelegate? { get set }
}

protocol TableViewDelegate: NSTableViewDelegate {
    func tableView(_ tableView: TableView, willChangeSortDescriptors newSortDescriptors: [NSSortDescriptor]);
}

extension KeydownDeleteHandler {
    
    func handleDeleteKeydown(with event: NSEvent) -> Bool {
        // get the characters in the event and ignore the modifiers
        if let character = event.charactersIgnoringModifiers?.unicodeScalars.first?.value,
            [UInt32(NSDeleteCharacter),
             UInt32(NSDeleteFunctionKey),
             UInt32(NSBackspaceCharacter)].contains(character) {
            // a delete key
            if let deleteDelegate = deleteDelegate {
                return deleteDelegate.handleDelete()
            }
        }
        
        return false
        
    }
    
}

class TableView: NSTableView, KeydownDeleteHandler {
    
    #if TARGET_INTERFACE_BUILDER
    @IBOutlet open weak var deleteDelegate: AnyObject?
    #else
    open weak var deleteDelegate: DeleteDelegate?
    #endif
    @IBOutlet var nextTabView: NSView?
    @IBOutlet var previousTabView: NSView?
    
    var disableTabEditing = false

    override func keyDown(with event: NSEvent) {
        if handleDeleteKeydown(with: event) {
            return
        }
        // get the characters in the event and ignore the modifiers
        if let character = event.charactersIgnoringModifiers?.unicodeScalars.first?.value {
            switch character {
//            case UInt32(NSDeleteCharacter), UInt32(NSDeleteFunctionKey), UInt32(NSBackspaceCharacter):
//                // a delete key
//                if let delegate = delegate as? TableViewDelegate,
//                    let deleteSelectionInTableView = delegate.deleteSelectionInTableView {
//                    deleteSelectionInTableView(self)
//                }
            case UInt32(NSTabCharacter) where disableTabEditing:
                window?.makeFirstResponder(nextTabView ?? nextKeyView)
            case UInt32(NSBackTabCharacter) where disableTabEditing:
                window?.makeFirstResponder(previousTabView ?? previousKeyView)
            default:
                break
            }
        }
        
        // we didn't handle the event, let super handle it
        super.keyDown(with: event)
    }
    
}

class InvisibleButton: NSButton {
    //  Dummy class to identify a button the should be revealed only on mouse over.
}

class InvisibleButtonTableCellView: NSTableCellView {
    
    var invisibleButtons: Set<InvisibleButton>?
    var trackingArea: NSTrackingArea?
    var mouseInside = false
    
    override func awakeFromNib() {
        super.awakeFromNib()

        invisibleButtons = Set(subviews.flatMap {
            return ($0 as? InvisibleButton)
        })
        
    }
    
    func mouseEntered() {
        
        // set the inside flag
        mouseInside = true

        // specialized check for managing Hide Folder object
        guard let hideFolder = objectValue as? HideFolder else { return }

        invisibleButtons?.forEach { button in
            var hide = hideFolder.hidden
            let resolved = hideFolder.resolved
            // avoid inspecting the binding info to retrieve the button action bound to the cell's object value
            // use tag 0 that stands for @selector(deleteSelection)
            if (hide && button.tag == 0) {
                hide = resolved
            }
            // use tag 1 that stands for @selector(revealFile)
            if button.tag == 1 {
                hide = !resolved ||
                    (hideFolder.hidden &&
                        !UserDefaults.standard.bool(forKey: Preferences.Key.makeItemsVisibleAtDoubleClick))
            }
//            if (!hide && button.tag == 1) {
//                hide = !resolved
//            }
            // act only if needed
            if hide != button.isHidden {
                button.isHidden = hide
            }
        }
        
    }
    
    func mouseExited() {
        
        // clear the inside flag
        mouseInside = false
        
        invisibleButtons?.forEach { $0.isHidden = true }

    }
    
}

class SizableTextTableRowView: NSTableRowView {
    
    var textSize = CGFloat(12.0)
    
    func setupRow() {
        (0..<numberOfColumns).forEach { (i) in
            if let view = view(atColumn: i) as? NSTableCellView,
                let textField = view.textField,
                let font = textField.font {
                textField.font = NSFontManager.shared().convert(font, toSize: textSize)
            }
        }
    }
}

class InvisibleButtonsTableRowView: SizableTextTableRowView {
    
    let rowIdentifier = "InvisibleButtonsRowView"
    let invisibleButtonsCellTrackingAreaIdentifier = "invisibleButtonsCellTrackingArea"
    let trackingOptions: NSTrackingAreaOptions = [.mouseEnteredAndExited,
                                                  .inVisibleRect,
                                                  .activeInKeyWindow]
    /**
     A set holding the cells containing buttons to be shown on mouse over.
     */
    var invisibleButtonsCells: Set<InvisibleButtonTableCellView>?
    /**
     A flag to signal if mouse is hovering inside the tracking area.
     */
    var mouseInside = false
    
    override func awakeFromNib() {
        super.awakeFromNib()
        
        identifier = rowIdentifier
        
        setupRow()
    }
    
    override func setupRow() {
        super.setupRow()
        
        // init the invisible buttons set
        var invisibles = Set<InvisibleButtonTableCellView>()
        (0..<numberOfColumns).forEach { (i) in
            if let view = view(atColumn: i) as? InvisibleButtonTableCellView {
                // find hidden button cell subviews and add them to the set
                invisibles.insert(view)
            }
        }
        
        // store them
        invisibleButtonsCells = invisibles
        
        // create the area that will track mouse
        addTrackingArea(NSTrackingArea(rect: bounds,
                                       options: trackingOptions,
                                       owner: self,
                                       userInfo: [invisibleButtonsCellTrackingAreaIdentifier: true]))
        
    }
    
    override func updateTrackingAreas() {
        // make sure super does its job
        super.updateTrackingAreas()
        
        // remove all tracking areas we may have created
        for trackingArea in trackingAreas {
            if let _ = trackingArea.userInfo?[invisibleButtonsCellTrackingAreaIdentifier] {
                removeTrackingArea(trackingArea)
                // we know we may have created just one tracking area, so no need to go on
                break
            }
        }
        
        // set tracking options
        var options = trackingOptions
        if mouseInside {
            // we know mouse is already inside, add this info to the options
            options.insert(.assumeInside)
        }
        
        // add the new tracking area
        addTrackingArea(NSTrackingArea(rect: bounds,
                                       options: options,
                                       owner: self,
                                       userInfo: [invisibleButtonsCellTrackingAreaIdentifier: true]))
        
    }
    
    override func mouseEntered(with event: NSEvent) {
        // set the inside flag
        mouseInside = true
        
        invisibleButtonsCells?.forEach { $0.mouseEntered() }

        // pass event to super
        super.mouseEntered(with: event)
        
    }
    
    override func mouseExited(with event: NSEvent) {
        // clear the inside flag
        mouseInside = false
        
        invisibleButtonsCells?.forEach { $0.mouseExited() }
        
        // pass event to super
        super.mouseExited(with: event)
        
    }
    
}

class VerticalCenterTextFieldCell: NSTextFieldCell {
    
    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        // make sure we got some font to work with
        guard let font = font else { return  rect }
        
        // get our text
        let string = NSAttributedString(string: stringValue, attributes: [NSFontAttributeName : font])
        // get the size of the rendered text
        let size = string.size()
        // get the available bounds for drawing the text
        var rect = super.drawingRect(forBounds: rect)
        if (size.width <= rect.size.width) {
            // the width required to draw our text is within the available bounds, let's center the text vertically
            rect.origin.y = (rect.size.height - size.height) / 2;
            rect.size.height = size.height;
        }
        return rect;

    }
    
}
