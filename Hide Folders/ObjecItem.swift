//
//  ObjecItem.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 27-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

//public var objectLabelHeight = CGFloat(44.0)

// MARK: Value Transformers

/**
 Convert a size to a double representing its width.
 */
class SizeToDoubleTransformer: ValueTransformer {
    
    override func transformedValue(_ value: Any?) -> Any? {
        if let size = value as? NSSize {
            return floor(Double(size.width)) //max(size.width, size.height)
        }
        return Double(0)
    }
    
    override func reverseTransformedValue(_ value: Any?) -> Any? {
        if let x = CGFloat(value) {
            let f = floor(x)
            return NSMakeSize(f, f)
        }
        return NSZeroSize
    }
    
}

/**
 The object that represents an item in our collection view.
 */
class ObjectItem: NSCollectionViewItem {
    
//    public static var objectLabelHeight = CGFloat(44.0)

//    var objectLabelHeight: CGFloat {
//        guard let textField = textField else { return CGFloat(44.0) }
//        return floor(textField.bounds.height)
//    }
//    var objectIconOffset: CGFloat {
//        return (LayoutGeo.objectIconInset * 2) + objectLabelHeight + 4
//    }
    
    var itemHiddenContext = 0

    override var representedObject: Any? {
        willSet {
            guard let hideFolder = newValue as? HideFolder else { return }
            
            if hideFolder.hidden {
                // update alpha
                imageView?.alphaValue = SecretFolder.invisibleAlpha
            }
            
        }
        didSet {
            guard let hideFolder = representedObject as? HideFolder else { return }
            
            // observe hidden prop
            hideFolder.addObserver(self,
                                   forKeyPath: HideFolder.Key.hidden,
                                   options: .new,
                                   context: &itemHiddenContext)
        }
    }
    
    func animateViewAlpha(_ hidden: Bool) {
        imageView?.animator().alphaValue = hidden ? SecretFolder.invisibleAlpha : 1.0
    }
    
    deinit {
        // remove hidden prop observing
        (representedObject as AnyObject).removeObserver(self,
                                                         forKeyPath: HideFolder.Key.hidden)
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if context == &itemHiddenContext,
            let hidden = change?[.newKey] as? Bool {
            animateViewAlpha(hidden)
        }
    }
    
    /**
     Name space for useful keys.
     */
    struct Key {
        static let identifier = "Object"
    }

    override class func keyPathsForValuesAffectingValue(forKey key: String) -> Set<String> {
        var set = super.keyPathsForValuesAffectingValue(forKey: key)
        
        // changes to the represented object will affect the attributed string prop.
        if key == #keyPath(attributedString) {
            set.insert(#keyPath(representedObject))
        }
        return set
    }

    /**
     Hook to the width constraint of the item view.
     */
    @IBOutlet weak var imageWidthConstraint: NSLayoutConstraint!
    
    /**
     A Shadow for for the text on colored background.
     */
    private var shadow: NSShadow = {
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0.5, height: -0.5)
        shadow.shadowBlurRadius = 5.0
        shadow.shadowColor = .black
        return shadow
    }()
    
    /**
     The paragraph style for the attributed string used in our label.
     */
    private var paragraphStyle: NSParagraphStyle = {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        return paragraphStyle
    }()
    
    /**
     The cached attributed string used in our label.
     */
    private var _attributedString: NSAttributedString?
    
    override var highlightState: NSCollectionViewItemHighlightState {
        didSet {
            if let view = view as? ObjectItemView {
                // update the highlight state of our view
                view.highlightState = highlightState
                // reset the cached attributed string
                updateLabel()
            }
        }
    }
    
    override var isSelected: Bool {
        didSet {
            guard isSelected != oldValue else { return }
            // update the selected state of our views
            if let view = view as? ObjectItemView {
                view.isSelected = isSelected
            }
            if let imageView = imageView as? ObjectItemImageView {
                imageView.isSelected = isSelected
            }
            if let textField = textField as? ObjectItemTextField {
                textField.isSelected = isSelected
            }

            // reset the cached attributed string
//            updateLabel()
        }
    }
    
    override var draggingImageComponents: [NSDraggingImageComponent] {
        // get default drgging compnents
        let components = super .draggingImageComponents
        // make sure we got all necessary stuff (i.e. an objectItem view, a label component, a label image)
        guard let objectItemView = view as? ObjectItemView,
            let labelComponent = components.first(where: { $0.key == NSDraggingImageComponentLabelKey }),
            let labelImage = labelComponent.contents as? NSImage else { return components }
        
        // get a selection background
        let image = objectItemView.labelBackgroundImage
        // get a center point for the label
        let origin = NSPoint(x: (image.size.width - labelImage.size.width) / 2,
                             y: (image.size.height - labelImage.size.height) / 2)
        
        // draw label over background
        image.lockFocus()
        labelImage.draw(in: NSRect(origin: origin, size: labelImage.size))
        image.unlockFocus()
        
        // update label component content and frame
        labelComponent.contents = image
        labelComponent.frame = objectItemView.labelRect

        // return updated components
        return components
        
    }
    
    
    var isDragging = false {
        didSet {
            guard isSelected != oldValue else { return }
            // update the selected state of our views
            if let view = view as? ObjectItemView {
                view.isSelected = isSelected
            }
            if let imageView = imageView as? ObjectItemImageView {
                imageView.isSelected = isSelected
            }
            if let textField = textField as? ObjectItemTextField {
                textField.isSelected = isSelected
            }
        }
    }
    
    /**
     The cached attributed string used in our label.
     */
    dynamic var attributedString: NSAttributedString? {
        if let attributedString = _attributedString {
            // got a cached attributed string, return it
            return attributedString
        }
        
        // create the attributed string for our label
        guard let item = representedObject as? HideFolder,
            let textField = textField,
            let font = textField.font,
            let collectionView = collectionView as? CollectionView else { return nil }

        let whiteBackground = (collectionView.backgroundStyle == .white)
        
        var attributes: [String: Any] = [NSFontAttributeName: font,
                                         NSParagraphStyleAttributeName: paragraphStyle]
        
        if whiteBackground {
            // on white background text has no shadow and its color changes depending on the selected state
            attributes[NSForegroundColorAttributeName] = {
                switch highlightState {
                case .forDeselection:
                    return NSColor.textColor
                case .forSelection:
                    return NSColor.alternateSelectedControlTextColor
                default:
                    return isSelected ? NSColor.alternateSelectedControlTextColor : NSColor.textColor
                }
            }()
        } else {
            // on colored or picture background text has a shadow and its color remains the same regardless of the selected state
            attributes[NSShadowAttributeName] = shadow
            attributes[NSForegroundColorAttributeName] = NSColor.alternateSelectedControlTextColor
        }

        return NSAttributedString(string: item.name, attributes: attributes)
    }

    override func mouseDown(with event: NSEvent) {
        super.mouseDown(with: event)
        
        if event.clickCount > 1 {
            // trigger double click
            (self.collectionView as? CollectionView)?.doubleClicked(self, with: event)
        }        
    }
    
    func updateIconSize(_ size: NSSize) {
        // update the image width constraint
        imageWidthConstraint.constant = size.width
        // update preferred max width of the label
        textField?.preferredMaxLayoutWidth = max(size.width, LayoutGeo.minimumObjectWidth)
    }

    func updateTextSize(_ size: CGFloat) {
        guard let textField = textField,
        let font = textField.font else { return }
        textField.font = NSFontManager.shared().convert(font, toSize: size)
        // clear cached attributed string
        updateLabel()
    }
    
    func updateLabel() {
        willChangeValue(forKey: #keyPath(attributedString))
        // clear cached attributed string
        _attributedString = nil
        didChangeValue(forKey: #keyPath(attributedString))
    }
    
}

/**
 The view used by the object item.
 */
class ObjectItemView: NSView {
    
    /**
     Draw states
     */
    enum State {
        case normal
        case selected
    }
    
    /**
     Name space for useful keys.
     */
    struct Key {
        static let name = "ObjectView"
    }

    /**
     Keep track of highlight state.
     */
    var highlightState = NSCollectionViewItemHighlightState.none {
        didSet {
            needsDisplay = true
        }
    }
    
    /**
     Keep track of selected state.
     */
    var isSelected = false {
        didSet {
            needsDisplay = true
        }
    }
    
    var isDragging = false {
        didSet {
            needsDisplay = true
        }
    }
    
    /**
     The rect reserved for the icon.
     */
    var iconRect: NSRect {
        return subviews.first { $0 is NSImageView }?.frame.insetBy(dx: -5.0, dy: -5.0) ??
            NSMakeRect(0, 0, bounds.width, bounds.width) // falls back to view bounds
    }
    
    /**
     The rect reserved for the label.
     */
    var labelRect: NSRect {
        return subviews.first { $0 is NSTextField }?.frame.insetBy(dx: -3.0, dy: -3.0) ??
            NSZeroRect // falls back to zero rect
    }
    
    /**
     Get a custom image component drawing a background for the label, not used because doesn't play well with standard dragging formation behavior of labels.
     */
    var labelBackgroundDraggingImageComponent: NSDraggingImageComponent {
        
        let component = NSDraggingImageComponent(key: "labelBackground")
        component.contents = labelBackgroundImage
        component.frame = labelRect
        
        return component

    }
    
    /**
     Get an image representing the label selected background.
     */
    var labelBackgroundImage: NSImage {
        let image = NSImage(size: labelRect.size)

        image.lockFocus()
        
        // the label rect
        drawSelectedBackgroundForLabel(at: NSRect(origin: NSZeroPoint, size: labelRect.size))

        image.unlockFocus()
        
        return image

    }
    
    override func rightMouseDown(with event: NSEvent) {
        if let item = nextResponder as? NSCollectionViewItem,
            !item.isSelected,
            let indexPath = item.collectionView.indexPath(for: item) {
            /* mimic Finder behavoiur for right click,
             if clicked item is not selected deselect any previously selected item
             and select only the clicked one
             */
            let previousSelectedIndexPaths = item.collectionView.selectionIndexPaths
            item.collectionView.selectionIndexPaths = [indexPath]
            item.collectionView.delegate?.collectionView?(item.collectionView, didDeselectItemsAt: previousSelectedIndexPaths)
            item.collectionView.delegate?.collectionView?(item.collectionView, didSelectItemsAt: [indexPath])
        }
        super.rightMouseDown(with: event)
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        // conform to superview dragging behaviour instead of implementing one of our own
        return superview?.draggingEntered(sender) ?? []
    }
    
    override func draggingEnded(_ sender: NSDraggingInfo?) {
        // conform to superview dragging behaviour instead of implementing one of our own
        superview?.draggingEnded(sender)
    }
    
    override func draw(_ dirtyRect: NSRect) {
        updateSelection()
    }
    
    override func hitTest(_ point: NSPoint) -> NSView? {
        if let view = super.hitTest(point),
            view != self {
            // make sure that the mouse touched any of our subviews
            return self
        }
        // but ignore touches on background (i.e. self)
        return nil
    }
    
    /**
     Draw a translucent background to highlight selected state.
     */
    func updateSelection() {
        
        switch highlightState {
        case .forDeselection:
            draw(.normal)
        case .forSelection:
            draw(.selected)
        default:
            draw(isSelected ? .selected : .normal)
        }
        
    }
    
    /**
     Draw the view in the passed state.
     - parameter state
     The state we must draw.
     */
    private func draw(_ state: State) {
        switch state {
        case .normal():
            NSColor.clear.setFill()
            NSRectFill(bounds)
            
        case .selected:
            // the icon square
            drawSelectedBackgroundForIcon(at: iconRect)
            
            // the label rect
            drawSelectedBackgroundForLabel(at: labelRect)
            
        }
    }

    /**
     Draw a selection square at the passed coordinates.
     */
    private func drawSelectedBackgroundForIcon(at frame: NSRect) {
        // the icon square
        NSColor(white: 0.25, alpha: 0.15).setFill()
        NSColor(white: 1.0, alpha: 0.25).setStroke()
        let iconBezierPath = NSBezierPath(roundedRect: frame, xRadius: 5.0, yRadius: 5.0)
        iconBezierPath.lineWidth = 2.0
        iconBezierPath.fill()
        iconBezierPath.stroke()
    }

    /**
     Draw a selection reounded rectangle at the passed coordinates.
     */
    private func drawSelectedBackgroundForLabel(at frame: NSRect) {
        // the label rect
        NSColor.alternateSelectedControlColor.setFill()
        NSColor(white: 1.0, alpha: 0.25).setStroke()
        let labelBezierPath = NSBezierPath(roundedRect: frame, xRadius: 5.0, yRadius: 5.0)
        labelBezierPath.lineWidth = 2.0
        labelBezierPath.fill()
        labelBezierPath.stroke()
    }

}

/**
 The image view used by the object item to display the icon.
 */
class ObjectItemImageView: NSImageView {
    
    /**
     Keep track of selected state.
     */
    var isSelected: Bool = false

    var isDragging = false {
        didSet {
            needsDisplay = true
        }
    }
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        // avoid to accept image drags, 
        // setting the editable bit is not enough since our superview accepts file drops and they get intercepted by the Image view
        unregisterDraggedTypes()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        // avoid to accept image drags,
        // setting the editable bit is not enough since our superview accepts file drops and they get intercepted by the Image view
        unregisterDraggedTypes()
    }
    
    override func hitTest(_ point: NSPoint) -> NSView? {
        
        if isSelected {
            // selected item detects hits on the whole view
            return super.hitTest(point)
        }
        
        // unselected item detects hits only on not transparent pix
        let point = convert(point, from: superview)
        
        if let image = image,
            image.hitTest(NSMakeRect(point.x, point.y, 1.0, 1.0),
                          withDestinationRect: imageRect,
                          context: nil,
                          hints: nil,
                          flipped: false) {
            return self
        }
        
        return nil
        
    }
    
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        // conform to superview dragging behaviour instead of implementing one of our own
        return superview?.draggingEntered(sender) ?? []
    }
    
    override func draggingEnded(_ sender: NSDraggingInfo?) {
        // conform to superview dragging behaviour instead of implementing one of our own
        superview?.draggingEnded(sender)
    }

}

/**
 The text field used by the object item to display the label.
 */
class ObjectItemTextField: NSTextField {
    
    /**
     Keep track of selected state.
     */
    var isSelected: Bool = false
 
    var isDragging = false {
        didSet {
            needsDisplay = true
        }
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        return superview?.draggingEntered(sender) ?? []
    }
    
    override func draggingEnded(_ sender: NSDraggingInfo?) {
        superview?.draggingEnded(sender)
    }

    
    // Commented out all methods for handling plain text labels

//    var isSelected: Bool = false {
//        didSet {
//            needsDisplay = true
//        }
//    }
//    
//   override  var frame: NSRect {
//        didSet {
//            if isSelected {
//                // when frame changes selected label may need refresh
//                superview?.needsDisplay = true
//            }
//        }
//    }
//    
//    override var wantsUpdateLayer: Bool {
//        // use layer mode
//        return true
//    }
//    
//    override func updateLayer() {
//        // just
//        updateSelection()
//    }

//    func updateSelection() {
//        if isSelected {
//            textColor = NSColor.alternateSelectedControlTextColor
//        } else {
//            textColor = NSColor.textColor
//        }
//    }
    
}

extension NSImageView {
    
    /**
     Get the rect of the contained image resized to fit and centered in the view.
     Should be perfected to account for all possible view settings such as ImageScaling and Alignment.
     */
    var imageRect: NSRect {
        
        if let imageSize = image?.size {
            
            let sourceWidth = imageSize.width
            let sourceHeight = imageSize.height
            
            let destinationWidth = bounds.size.width
            let destinationHeight = bounds.size.height

            // resize keeping proportions
            let scale = min((destinationWidth - 4) / sourceWidth, (destinationHeight - 4) / sourceHeight)
            let width = sourceWidth * scale
            let height = sourceHeight * scale

            // center image
            let x = (destinationWidth - width) / 2
            let y = (destinationHeight - height) / 2
            
            return NSMakeRect(x, y, width, height)
            
        }
        
        return NSZeroRect
    }
    
}
