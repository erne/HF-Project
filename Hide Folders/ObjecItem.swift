//
//  ObjecItem.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 27-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

public var objectLabelHeight = CGFloat(44.0)

// MARK: Value Transformers

class SizeToDoubleTransformer: ValueTransformer {
    
    override func transformedValue(_ value: Any?) -> Any? {
        if let size = value as? NSSize {
            return floor(Double(size.width)) //max(size.width, size.height)
        }
        return Double(0)
    }
    
    override func reverseTransformedValue(_ value: Any?) -> Any? {
        if let x = CGFloat(value) {  //CGFloatFromAny(value) {
            let f = floor(x)
            return NSMakeSize(f, f) // + objectLabelHeight)
        }
        return NSZeroSize
    }
    
//    func CGFloatFromAny(_ value: Any?) -> CGFloat? {
//        // try direct cast
//        var x = value as? CGFloat
//        // cast failed, try indirect cast
//        if x == nil {
//            if let double = (value as AnyObject).doubleValue {
//                x = CGFloat(double)
//            }
//        }
//        return x
//    }
    
}

class ObjectItem: NSCollectionViewItem {
    
    struct Key {
        static let identifier = "Object"
    }

    override class func keyPathsForValuesAffectingValue(forKey key: String) -> Set<String> {
        var set = super.keyPathsForValuesAffectingValue(forKey: key)
        
        if key == #keyPath(attributedString) {
            set.insert(#keyPath(representedObject))
        }
        
//        // build a predicate that will check if the passed key is one of the registration related UI objects
//        let predicate = NSPredicate(format: "SELF IN %@", [#keyPath(registrationButtonEnabled),
//                                                           #keyPath(registrationButtonTitle),
//                                                           #keyPath(registrationButtonTip)])
//        if predicate.evaluate(with: key) {
//            // key passed the predicate test, link it to the registration tab index value
//            set.insert(#keyPath(registrationTabIndex))
//        }
        
        return set
    }

    @IBOutlet weak var imageWidthConstraint: NSLayoutConstraint!
    
    private var shadow: NSShadow = {
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0.5, height: -0.5)
        shadow.shadowBlurRadius = 5.0
        shadow.shadowColor = .black
        return shadow
    }()
    
    private var paragraphStyle: NSParagraphStyle = {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        return paragraphStyle
    }()
    
    private var _attributedString: NSAttributedString?
    
    override var highlightState: NSCollectionViewItemHighlightState {
        didSet {
            if let view = view as? ObjectItemView {
                view.highlightState = highlightState
            }
        }
    }
    
    override var isSelected: Bool {
        didSet {
            guard isSelected != oldValue else { return }
//            willChangeValue(forKey: #keyPath(attributedString))
            if let view = view as? ObjectItemView {
                view.isSelected = isSelected
            }
            if let imageView = imageView as? ObjectItemImageView {
                imageView.isSelected = isSelected
            }
            if let textField = textField as? ObjectItemTextField {
                textField.isSelected = isSelected
            }
//            didChangeValue(forKey: #keyPath(attributedString))
            updateLabel()
        }
    }
    
    dynamic var attributedString: NSAttributedString? {
        if let attributedString = _attributedString {
            return attributedString
        }
        guard let item = representedObject as? HideFolder,
            let textField = textField,
            let font = textField.font,
            let collectionView = collectionView as? CollectionView else { return nil }

        let whiteBackground = (collectionView.backgroundStyle == .white)
        
        var attributes: [String: Any] = [NSFontAttributeName: font,
                                         NSParagraphStyleAttributeName: paragraphStyle]
        
        if whiteBackground {
            attributes[NSForegroundColorAttributeName] = isSelected ? NSColor.alternateSelectedControlTextColor : NSColor.textColor
        } else {
            attributes[NSShadowAttributeName] = shadow
            attributes[NSForegroundColorAttributeName] = NSColor.alternateSelectedControlTextColor
        }

        return NSAttributedString(string: item.name, attributes: attributes)
    }

    override func viewDidLoad() {
        
        if let textField = textField {
            objectLabelHeight = floor(textField.bounds.height)
        }
    }
    
    override func mouseDown(with event: NSEvent) {
        super.mouseDown(with: event)
        
        if event.clickCount > 1 {
            (self.collectionView as? CollectionView)?.doubleClicked(self, with: event)
        }        
    }
    
    func updateIconSize(_ size: NSSize) {
        imageWidthConstraint.constant = size.width
        textField?.preferredMaxLayoutWidth = max(size.width, LayoutGeo.minimumObjectWidth)
    }

    func updateTextSize(_ size: CGFloat) {
        guard let textField = textField,
        let font = textField.font else { return }
        textField.font = NSFontManager.shared().convert(font, toSize: size)
//        objectLabelHeight = textField.bounds.height
        updateLabel()
        if let _ = attributedString {
            objectLabelHeight = floor(textField.bounds.height)
        }
    }
    
    func updateLabel() {
        willChangeValue(forKey: #keyPath(attributedString))
        _attributedString = nil
        didChangeValue(forKey: #keyPath(attributedString))
    }
    
}

class ObjectItemView: NSView {
    
    struct Key {
        static let name = "ObjectView"
    }

    var highlightState = NSCollectionViewItemHighlightState.none {
        didSet {
            needsDisplay = true
        }
    }
    
    var isSelected = false {
        didSet {
            needsDisplay = true
        }
    }
    
    var iconRect: NSRect {
        for view in subviews {
            if let iconView = view as? NSImageView {
                return iconView.frame.insetBy(dx: -5.0, dy: -5.0)
            }
        }
        return NSMakeRect(0, 0, bounds.width, bounds.width)
    }
    
    var labelRect: NSRect {
        for view in subviews {
            if let labelView = view as? NSTextField {
                return labelView.frame.insetBy(dx: -3.0, dy: -3.0)
            }
        }
        return NSZeroRect
    }
    
    override func rightMouseDown(with event: NSEvent) {
        if let item = nextResponder as? NSCollectionViewItem,
            !item.isSelected,
            let indexPath = item.collectionView.indexPath(for: item) {
            let previousSelectedIndexPaths = item.collectionView.selectionIndexPaths
            item.collectionView.selectionIndexPaths = [indexPath]
            item.collectionView.delegate?.collectionView?(item.collectionView, didDeselectItemsAt: previousSelectedIndexPaths)
            item.collectionView.delegate?.collectionView?(item.collectionView, didSelectItemsAt: [indexPath])
        }
        super.rightMouseDown(with: event)
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        return superview?.draggingEntered(sender) ?? []
    }
    
//    override func draggingExited(_ sender: NSDraggingInfo?) {
//        superview?.draggingExited(sender)
//    }
    
    override func draggingEnded(_ sender: NSDraggingInfo?) {
        superview?.draggingEnded(sender)
    }
    
    func updateSelection() {
        
        if highlightState == .forSelection || isSelected {
            // the icon square
            NSColor(white: 0.25, alpha: 0.15).setFill()
            NSColor(white: 1.0, alpha: 0.25).setStroke()
            let iconBezierPath = NSBezierPath(roundedRect: iconRect, xRadius: 5.0, yRadius: 5.0)
            iconBezierPath.lineWidth = 2.0
            iconBezierPath.fill()
            iconBezierPath.stroke()
            
            // the label rect
            NSColor.alternateSelectedControlColor.setFill()
//            NSColor(white: 1.0, alpha: 0.15).setStroke()
            let labelBezierPath = NSBezierPath(roundedRect: labelRect, xRadius: 5.0, yRadius: 5.0)
            labelBezierPath.lineWidth = 2.0
            labelBezierPath.fill()
            labelBezierPath.stroke()
        
        } else {
//            Swift.print("clearing")
            NSColor.clear.setFill()
            NSRectFill(bounds)
        }
        
    }
    
    override func draw(_ dirtyRect: NSRect) {
        updateSelection()
    }
    
    override func hitTest(_ point: NSPoint) -> NSView? {
        if let view = super.hitTest(point),
            view != self {
            return self
        }
        return nil
    }

}

class ObjectItemImageView: NSImageView {
    
    var isSelected: Bool = false
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        unregisterDraggedTypes()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        unregisterDraggedTypes()
    }
    
    override func hitTest(_ point: NSPoint) -> NSView? {
        
        if isSelected {
            return super.hitTest(point)
        }
        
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
        return superview?.draggingEntered(sender) ?? []
    }
    
    //    override func draggingExited(_ sender: NSDraggingInfo?) {
    //        superview?.draggingExited(sender)
    //    }
    
    override func draggingEnded(_ sender: NSDraggingInfo?) {
        superview?.draggingEnded(sender)
    }

}

class ObjectItemTextField: NSTextField {
    
    var isSelected: Bool = false {
        didSet {
            needsDisplay = true
        }
    }
    
   override  var frame: NSRect {
        didSet {
            if isSelected {
                superview?.needsDisplay = true
            }
        }
    }
    
    override var wantsUpdateLayer: Bool {
        return true
    }
    
    override func updateLayer() {
        updateSelection()
    }
    
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        return superview?.draggingEntered(sender) ?? []
    }
    
    override func draggingEnded(_ sender: NSDraggingInfo?) {
        superview?.draggingEnded(sender)
    }

    func updateSelection() {
        if isSelected {
            textColor = NSColor.alternateSelectedControlTextColor
        } else {
            textColor = NSColor.textColor
        }
    }
    
}

extension NSImageView {
    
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
