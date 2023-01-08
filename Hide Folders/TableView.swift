//
//  TableView.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 10-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 Listen to delete notifications.
 */
@objc protocol DeleteDelegate: AnyObject {
    //  Handle delete command
    @discardableResult func handleDelete() -> Bool
}

/**
 Handle a delete key event and notify a delegate.
 */
protocol KeydownDeleteHandler {
    // mantain a delete delegate
    var deleteDelegate: DeleteDelegate? { get set }
}

/**
 Listen to table view events.
 */
protocol TableViewDelegate: NSTableViewDelegate {
    /** Notify that table view sort is about to change.
     - parameter tableView
     The table view whose sort is about to change.
     - parameter newSortDescriptors
     The sort descriptors that are going to be applied.
     */
    func tableView(_ tableView: TableView, willChangeSortDescriptors newSortDescriptors: [NSSortDescriptor]);
}

extension KeydownDeleteHandler {
    
    /**
     Inspects the passed keydown event and if it's a delete key invokes the delegate to handle the deletion.
     - parameter event
     The key down event to inspect.
     - returns 
     true if the event represents a delete and the delegate handles it, false otherwise.
     */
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

/**
 A custom table view we use in our main window. 
 */
class TableView: NSTableView, KeydownDeleteHandler {

    #if TARGET_INTERFACE_BUILDER
    // workaround to allow the setting of this prop from interface builder, which requires less strict typing
    @objc @IBOutlet open weak var deleteDelegate: AnyObject?
    #else
    // make sure the prop gets properly typed
    @objc open weak var deleteDelegate: DeleteDelegate?
    #endif

    /**
     Use this outlet to determine which view should get the first responder status when tab key is pressed and tab editing is disabled.
     */
    @IBOutlet var nextTabView: NSView?
    /**
     Use this outlet to determine which view should get the first responder status when back tab key is pressed and tab editing is disabled.
     */
   @IBOutlet var previousTabView: NSView?

    /**
     Set this to true if we want to override the defalut cell editing on tab key behaviour.
     */
    var disableTabEditing = false

    override func keyDown(with event: NSEvent) {
        // first check for delete key
        if handleDeleteKeydown(with: event) {
            // handled it so return here
            return
        }
        // get the characters in the event and ignore the modifiers
        if let character = event.charactersIgnoringModifiers?.unicodeScalars.first?.value {
            switch character {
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

class HideFolderTableCellView: NSTableCellView {

    /**
     An observer watching for the hidden state of the represented Hide Folder object
     */
    var hiddenObserver: HiddenObserver?
    
    override var objectValue: Any? {
        willSet {
            guard let hideFolder = newValue as? HideFolder else { return }
            
            // update alpha
            updateViewAlpha(hideFolder.hidden)
        }
        didSet {
            // observe the hidden prop of new object, if any
            if let hideFolder = objectValue as? HideFolder {
                // set up an observer, make sure we pass a weak self to avoid retain cycles
                hiddenObserver = HiddenObserver(hideFolder) { [weak self] hidden in
                    self?.updateViewAlpha(hidden, animate: true)
                }
            } else {
                // destroy the observer thus clearing any previous observation
                hiddenObserver = nil
            }
        }
    }
    
    // Safety net, should not be necessary since the objectValue mechanism ensures that observer is properly nulled.
//    override func viewDidMoveToWindow() {
//        super.viewDidMoveToWindow()
//        if window == nil {
//            // destroy the observer thus clearing any previous observation and ensuring HideFolderTableCellView can be deallocated
//            hiddenObserver = nil
//        }
//    }
    
}

extension HideFolderTableCellView: DimmableViewHolder {
    // just conform to the DimmableViewHolder protocol
}

class SizableTextTableRowView: NSTableRowView {
    
    static let rowIdentifier = NSUserInterfaceItemIdentifier(rawValue: "SizableTextTableRowView")

    var textSize = CGFloat(12.0)

    override func awakeFromNib() {
        super.awakeFromNib()
        
        // set the row identifier
        identifier = Self.rowIdentifier
        
        // set up the row
        setupRow()
    }

    func setupRow() {
        (0..<numberOfColumns).forEach { (i) in
            if let view = view(atColumn: i) as? NSTableCellView,
                let textField = view.textField,
                let font = textField.font {
                textField.font = NSFontManager.shared.convert(font, toSize: textSize)
            }
        }
    }
}

class VerticalCenterTextFieldCell: NSTextFieldCell {
    
    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        // make sure we got some font to work with
        guard let font = font else { return  rect }
        
        // get our text
        let string = NSAttributedString(string: stringValue, attributes: [.font : font])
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

/**
 Dummy class to identify a button the should be revealed only on mouse over.
 */
class InvisibleButton: NSButton {
    //  Dummy class
}

/**
 Table cell subclass that can reveal hidden buttons when mouse hovers over it.
 */
class InvisibleButtonTableCellView: NSTableCellView {
    
    /**
     Store a set of invisible buttons.
     */
    var invisibleButtons: Set<InvisibleButton>?
    /**
     
     */
//    var trackingArea: NSTrackingArea?
    /**
     Keep track of mouse inside state.
     */
    var mouseInside = false
    
    override func awakeFromNib() {
        super.awakeFromNib()

        /**
         Detect and store the invisible buttons.
         */
        invisibleButtons = Set(subviews.compactMap {
            return ($0 as? InvisibleButton)
        })
        
    }
    
    func mouseEntered() {
        
        // set the inside flag
        mouseInside = true

        // specialized check for managing Hide Folder object
        guard let hideFolder = objectValue as? HideFolder else { return }

        invisibleButtons?.forEach { button in
            let hide = {
                switch button.tag {
                case 0: // use tag 0 that stands for @selector(deleteSelection)
                    return !hideFolder.couldBeDeleted
                case 1: // use tag 1 that stands for @selector(revealFile)
                    return !hideFolder.couldBeRevealed
                default:
                    return false
                }
            }()
            if hide != button.isHidden {
                button.isHidden = hide
            }
        }

            
//            var hide = hideFolder.hidden
//            let resolved = hideFolder.resolved
//            // avoid inspecting the binding info to retrieve the button action bound to the cell's object value
//            // use tag 0 that stands for @selector(deleteSelection)
//            if (hide && button.tag == 0) {
//                hide = resolved
//            }
//            // use tag 1 that stands for @selector(revealFile)
//            if button.tag == 1 {
//                hide = !resolved ||
//                    (hideFolder.hidden &&
//                        !UserDefaults.standard.bool(forKey: Preferences.Key.makeItemsVisibleAtDoubleClick))
//            }
//            // act only if needed
//            if hide != button.isHidden {
//                button.isHidden = hide
//            }
//        }
        
    }
    
    func mouseExited() {
        
        // clear the inside flag
        mouseInside = false
        
        // hide all invisibles
        invisibleButtons?.forEach { $0.isHidden = true }

    }
    
}

/**
 Table row subclass that can reveal hidden buttons when mouse hovers over it.
 */
class InvisibleButtonsTableRowView: SizableTextTableRowView {
    
    /**
     Name space for identifier constants
     */
    struct Identifier {
        static let row = NSUserInterfaceItemIdentifier(rawValue: "InvisibleButtonsRowView")
        static let invisibleButtonsCellTrackingArea = "invisibleButtonsCellTrackingArea"
    }
    
    /**
     Name space for options constants
     */
    struct Options {
        static let tracking: NSTrackingArea.Options = [.mouseEnteredAndExited,
                                                      .inVisibleRect,
                                                      .activeInKeyWindow]
    }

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
        
        // set the row identifier
        identifier = Identifier.row
        
        // set up the row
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
                                       options: Options.tracking,
                                       owner: self,
                                       userInfo: [Identifier.invisibleButtonsCellTrackingArea: true]))
        
    }
    
    override func updateTrackingAreas() {
        // make sure super does its job
        super.updateTrackingAreas()
        
        // remove all tracking areas we may have created
        for trackingArea in trackingAreas {
            if let _ = trackingArea.userInfo?[Identifier.invisibleButtonsCellTrackingArea] {
                removeTrackingArea(trackingArea)
                // call the exit event
                invisibleButtonsCells?.forEach { $0.mouseExited() }
                // we know we may have created just one tracking area, so no need to go on
                break
            }
        }
        
        // set tracking options
        var options = Options.tracking
        if mouseInside {
            // we know mouse is already inside, add this info to the options
            options.insert(.assumeInside)
        }
        
        // add the new tracking area
        addTrackingArea(NSTrackingArea(rect: bounds,
                                       options: options,
                                       owner: self,
                                       userInfo: [Identifier.invisibleButtonsCellTrackingArea: true]))
        
    }
    
    override func mouseEntered(with event: NSEvent) {
        // set the inside flag
        mouseInside = true
        
        // call the event
        invisibleButtonsCells?.forEach { $0.mouseEntered() }

        // pass event to super
        super.mouseEntered(with: event)
        
    }
    
    override func mouseExited(with event: NSEvent) {
        // clear the inside flag
        mouseInside = false
        
        // call the event
        invisibleButtonsCells?.forEach { $0.mouseExited() }
        
        // pass event to super
        super.mouseExited(with: event)
        
    }
    
}
