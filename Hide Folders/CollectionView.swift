//
//  CollectionView.swift
//  Hide Folders
//
//  Created by Erne on 20-02-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 Protocol to handle our Collection View.
 */
protocol CollectionViewDelegate: NSCollectionViewDelegate {
    /**
     Notify the delegate that the layout style is going to change.
     - parameter collectionView
     The Collection View sending the message.
     - parameter newStyle
     The style that is going to be applied.
     */
    func collectionView(_ collectionView: CollectionView, willChangeStyle newStyle: CollectionView.LayoutStyle)
    /**
     Notify the delegate that the user double clicked an item.
     - parameter collectionView
     The Collection View sending the message.
     - parameter indexPath
     The index path of the double-clicked item.
     - parameter event
     The event associated with the double-click.
     */
    func collectionView(_ collectionView: CollectionView, doubleClickedItemAt indexPath: IndexPath, with event: NSEvent)
}

/**
 Extend the LayoutStyle enum to conform to the Hashable protocol, uses Int to accomplish it.
 */
extension CollectionView.LayoutStyle: Hashable {
    
    /**
     Convenience failable init.
     - parameter style
     An Int representing the style.
     - parameter sortKey
     An optional string to be used to init an ordered style.
     - returns
     The configurated enum or nil on fail.
     */
    init?(_ style: Int, sortKey: String? = nil) {
        switch style {
        case 0:
            self = .free
        case 1:
            self = .grid
        case 2:
            self = .ordered(sortKey)
        default:
            return nil
        }
    }
    
    /**
     Return an integer representing the enum.
     */
    var integerRepresentation: Int {
        switch self {
        case .free:
            return 0
        case .grid:
            return 1
        case .ordered:
            return 2
        }
    }
    
    /**
     Conform to Equatable
     */
    static func ==(lhs: CollectionView.LayoutStyle, rhs: CollectionView.LayoutStyle) -> Bool {
        return (lhs.integerRepresentation == rhs.integerRepresentation)
    }
    
    /**
     Conform to Hashable
     */
    var hashValue: Int {
        return integerRepresentation.hashValue
    }
    
    /**
     Utility var to get the ordered key.
     */
    var sortKey: String? {
        if case let .ordered(key) = self {
            return key
        }
        return nil
    }
    
}

/**
 Our custom Collection view.
 */
class CollectionView: NSCollectionView, KeydownDeleteHandler {
    
    /**
     Enum to represent the background style.
     */
    enum BackgroundStyle: Int {
        case white
        case color
        case image
        case colorImage
    }
    
    /**
     Enum to represent the layout style.
     */
    enum LayoutStyle {
        case free
        case grid
        case ordered(String?)
        
    }

    /**
     A dictionary associating LayoutStyle keys with functions that will yield a fitting layout object.
     */
    var layouts: [LayoutStyle: () -> NSCollectionViewLayout] = [.free: { CollectionViewLayout() },
                                                                .grid: { CollectionViewLayout() },
                                                                .ordered(nil): { CollectionViewFlowLayout() }]

    /**
     The background view cast as our custom CollectionBackgroundView.
     */
    var collectionBackgroundView: CollectionBackgroundView? {
        return (backgroundView as? CollectionBackgroundView)
    }
    
    /**
     A var holding a view subclass that draws a focus ring, handling deferred to the background view.
     */
    var focusRing: FocusRing? {
//        willSet {
//            if let focusRing = newValue {
//                enclosingScrollView?.addSubview(focusRing)
//            } else {
//                focusRing?.removeFromSuperview()
//            }
//        }
        get {
            return collectionBackgroundView?.focusRing
        }
        set {
            collectionBackgroundView?.focusRing = focusRing
        }
    }
    /**
     Track if the view is being dropped on
     */
    var hasDropFocus = false {
        didSet {
//            needsDisplay = true
            collectionBackgroundView?.hasDropFocus = hasDropFocus
        }
    }
    
    var backgroundColor: NSColor = .white {
        didSet {
            if backgroundStyle == .color,
                let collectionBackgroundView = collectionBackgroundView {
                backgroundColors = [backgroundColor]
                collectionBackgroundView.color = backgroundColor
            }
        }
    }
    
    var backgroundImage: NSImage? = nil {
        didSet {
            if backgroundStyle == .image ,
                let collectionBackgroundView = collectionBackgroundView {
                collectionBackgroundView.image = backgroundImage
            }
        }
    }
    
    var backgroundStyle = BackgroundStyle.white {
        didSet {
            guard let collectionBackgroundView = collectionBackgroundView else { return }
            switch backgroundStyle {
            case .white:
                backgroundColors = [.white]
                collectionBackgroundView.color = .white
                collectionBackgroundView.image = nil
            case .color:
                backgroundColors = [backgroundColor]
                collectionBackgroundView.color = backgroundColor
                collectionBackgroundView.image = nil
            case .image:
                backgroundColors = [.white]
                collectionBackgroundView.color = .white
                collectionBackgroundView.image = backgroundImage
            case .colorImage:
                backgroundColors = [backgroundColor]
                collectionBackgroundView.color = backgroundColor
                collectionBackgroundView.image = backgroundImage
            }
            if oldValue == .white ||
                backgroundStyle == .white {
                visibleItems().forEach {
                    guard let objectItem = $0 as? ObjectItem else { return }
                    objectItem.updateLabel()
                }
            }
            needsDisplay = true
        }
    }

//    override var wantsUpdateLayer: Bool {
//        return true
//    }
    
    var layoutStyle = LayoutStyle.ordered("name") {
        willSet {
            (delegate as? CollectionViewDelegate)?.collectionView(self, willChangeStyle: newValue)
        }
        didSet {
            if (layoutStyle == oldValue ||
                layoutStyle == .free && oldValue == .grid) ||
                (layoutStyle == .grid && oldValue == .free) {
                return
            }
            
            // switch layouts
            if let layout = layouts[layoutStyle]?() {
                
//                if (layoutStyle == .ordered(nil) && oldValue == .ordered(nil)) {
//                    return
//                }

                if let currentLayout = collectionViewLayout as? ItemsHolder,
                    let newLayout = layout as? ItemsHolder {
                    newLayout.iconSize = currentLayout.iconSize
                    newLayout.textSize = currentLayout.textSize
                    newLayout.minimumInteritemSpacing = currentLayout.minimumInteritemSpacing
                    newLayout.minimumLineSpacing = currentLayout.minimumLineSpacing
                }
//                layout.invalidateLayout()
                DispatchQueue.main.async {
                    self.animator().collectionViewLayout = layout
                }
            }
        }
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        
        // just make sure background color is transparent when using a background view (should be ignored but it is not!)
        //        var colors = backgroundColors
        //        colors?.insert(.clear, at: 0)
        //        backgroundColors = [.clear]
        
        // set our custom background view
        let collectionBackgroundView = CollectionBackgroundView(frame: frame)
//        collectionBackgroundView.wantsLayer = true
        collectionBackgroundView.color = .white
        backgroundView = collectionBackgroundView
        
        //        layouts[.free] = collectionViewLayout as! CollectionViewLayout
        //        layouts[.ordered] = CollectionViewFlowLayout()
        
    }
    
//    override func awakeFromNib() {
//        // just make sure background color is transparent when using a background view (should be ignored but it is not!)
//        var colors = backgroundColors
//        colors?.insert(.clear, at: 0)
//        backgroundColors = colors
//        // set our custom background view
//        let collectionBackgroundView = CollectionBackgroundView(frame: frame)
//        collectionBackgroundView.color = .white
//        backgroundView = collectionBackgroundView
//    }

//    override func mouseMoved(with event: NSEvent) {
//        if let delegate = delegate as? CollectionViewDelegate {
//            if delegate.collectionView(self, mouseMovedAt: convert(event.locationInWindow, from: nil), with: event) {
//                return
//            }
//        }
//        super.mouseMoved(with: event)
//    }
    
    override func mouseDown(with event: NSEvent) {
        if let backgroundMessage = (backgroundView as? CollectionBackgroundView)?.messageText,
            !backgroundMessage.isHidden,
            backgroundMessage.interceptMouseDown(with: event) {
            return
        }
        super.mouseDown(with: event)
    }
    
    override func mouseUp(with event: NSEvent) {
        if let backgroundMessage = collectionBackgroundView?.messageText,
            !backgroundMessage.isHidden {
            backgroundMessage.mouseUp(with: event)
        }
        super.mouseUp(with: event)
    }
    
    override func setFrameSize(_ newSize: NSSize) {
        
        switch layoutStyle {
        case .free, .grid:
            let size = collectionViewLayout?.collectionViewContentSize ?? newSize
            super.setFrameSize(size)
            if let scrollView = enclosingScrollView {
                scrollView.hasHorizontalScroller = size.width > scrollView.frame.width
            }

        default:
            super.setFrameSize(newSize)
        }
        
//        if layoutStyle == .ordered(nil) {
//            super.setFrameSize(newSize)
//        } else {
//            let size = collectionViewLayout?.collectionViewContentSize ?? newSize
//            super.setFrameSize(size)
//            if let scrollView = enclosingScrollView {
//                scrollView.hasHorizontalScroller = size.width > scrollView.frame.width
//            }
//        }
        
    }
    
    // MARK: Drag and drop
    
    override func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        // default implementation discards selection, but we want to mantain it in this override
        let currentSelection = selectionIndexPaths
        super.draggingSession(session, endedAt: screenPoint, operation: operation)
        selectItems(at: currentSelection, scrollPosition: [])
    }
    
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let operation = super.draggingEntered(sender)
        if operation.contains(.copy) {
            hasDropFocus = true
        }
        return operation
    }
    
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        return super.performDragOperation(sender)
    }
    
    override func draggingExited(_ sender: NSDraggingInfo?) {
        hasDropFocus = false
        return super.draggingExited(sender)
    }
 
    override func draggingEnded(_ sender: NSDraggingInfo?) {
        focusRing = nil
        hasDropFocus = false
    }

//    override func draw(_ dirtyRect: NSRect) {
//        super.draw(dirtyRect)
//        updateFocus()
//    }
    
//    override func updateLayer() {
//        updateFocus()
//    }
    
    func doubleClicked(_ item: NSCollectionViewItem, with event: NSEvent) {
        if let indexPath = indexPath(for: item) {
            (delegate as? CollectionViewDelegate)?.collectionView(self, doubleClickedItemAt: indexPath, with: event)
        }
    }
    
//    func updateFocus() {
//        if hasDropFocus {
//            // draw blue focus ring
//            let focusRing = self.focusRing ?? {
//                // create the focus ring view if needed
//                var frame = visibleRect
//                frame.origin.x = 0.0 //+= 2.0
//                frame.origin.y = 0.0
//                frame.size.width += 1.0
//                frame.size.height += 1.0
//                let focusRing = FocusRing(frame: frame)
//                self.focusRing = focusRing
//                return focusRing
//                }()
//            
//            focusRing.borderColor = NSColor.keyboardFocusIndicatorColor.withAlphaComponent(0.50) //alternateSelectedControlColor
//            //blue.blended(withFraction: 0.35, of: .green)
//            
//        } else {
//            focusRing?.borderColor = nil
//        }
//    }
    
    // MARK: Keydown delete handler protocol
    
    #if TARGET_INTERFACE_BUILDER
    @IBOutlet open weak var deleteDelegate: AnyObject?
    #else
    open weak var deleteDelegate: DeleteDelegate?
    #endif
 
    override func keyDown(with event: NSEvent) {
        if handleDeleteKeydown(with: event) {
            return
        }
        super.keyDown(with: event)
    }
    
}

class FocusRing: NSView {
    
    var focusWidth = CGFloat(2.0)
    var borderColor: NSColor? {
        didSet {
            needsDisplay = true
        }
    }
    
    override var wantsUpdateLayer: Bool {
        return true
    }
    
    override func updateLayer() {
        if let layer = layer {
            layer.borderColor = borderColor?.cgColor
            layer.borderWidth = (borderColor != nil) ? focusWidth : CGFloat(0.0)
        }
    }
    
}

/**
 A protocol for the delegate of Collection View Layout.
 */
protocol CollectionViewLayoutDelegate {
    /**
     Ask the delegate for the appropriate layout attributes of our items.
     - parameter collectionView
     The collection view that will apply the layout.
     - parameter layout
     The layout asking for for attributes.
     - returns
     An array of layout attributes to be applied to the collection view items.
     */
    func layoutAttributesForCollectionView(_ collectionView: CollectionView, layout: ItemsHolder) -> [NSCollectionViewLayoutAttributes]

    /**
     Notify the delegate that the collection view items size is about to change.
     - parameter collectionView
     The collection view that will apply the layout.
     - parameter layout
     The layout asking for for attributes.
     - parameter newValue
     The new size for collection view items.
     */
    func collectionViewItemWillChangeSize(_ collectionView: CollectionView, layout: ItemsHolder, newValue: NSSize)
}

// MARK: - Layout

protocol ItemsHolder: class {
//    var contentSize: NSSize { get set }
//    var layoutAttributes: [NSCollectionViewLayoutAttributes] { get set }
    var iconSize: NSSize { get set }
    var itemSize: NSSize { get set }
    var textSize: CGFloat { get set }
    var minimumLineSpacing: CGFloat { get set }
    var minimumInteritemSpacing: CGFloat { get set }
}

struct LayoutGeo {
    static let minimumIconSize = 16
    static let maximumIconSize = 512
    static let minimumObjectWidth = CGFloat(166)
    static let minimumObjectHeight = CGFloat(60)
    static let objectIconInset = CGFloat(6)
    static let objectIconOffset = (objectIconInset * 2) + objectLabelHeight + 4
}

extension ItemsHolder where Self: NSCollectionViewLayout {
    
    func willSetIconSize(_ iconSize: NSSize) {
        collectionView?.visibleItems().forEach {
            guard let objectItem = $0 as? ObjectItem else { return }
            objectItem.updateSize(iconSize)
        }
    }
    
    func didSetIconSize(_ size: NSSize) {
        
//        let w = floor(size.width + (objectIconInset * 2))
//        let h = floor(size.height + objectIconOffset)
////        let w = (size.width + (objectIconInset * 2))
////        let h = (size.height + objectIconOffset)
//       let newSize = NSSize(width: max(w, minimumObjectWidth), height: max(h, minimumObjectHeight))
//        
////        itemSize = NSSize(width: 250, height: 450)
//        
//        itemSize = newSize
        
        itemSize = NSMakeSize(max(floor(iconSize.width + (LayoutGeo.objectIconInset * 2)), LayoutGeo.minimumObjectWidth), max(floor(iconSize.height + LayoutGeo.objectIconOffset), LayoutGeo.minimumObjectHeight))
    }
 
    func willSetItemSize(_ itemSize: NSSize) {
        if let collectionView = collectionView as? CollectionView,
            let delegate = collectionView.delegate as? CollectionViewLayoutDelegate {
            delegate.collectionViewItemWillChangeSize(collectionView, layout: self, newValue: itemSize)
        }
    }
    
    func didSetItemSize(_ itemSize: NSSize) {
        invalidateLayout()
    }
    
    func willSetTextSize(_ textSize: CGFloat) {
        collectionView?.visibleItems().forEach {
            guard let objectItem = $0 as? ObjectItem else { return }
            objectItem.updateTextSize(textSize)
        }
    }
    
    func didSetTextSize(_ textSize: CGFloat) {
        invalidateLayout()
    }
//
//    func getContentSize() -> NSSize {
//        if let size = collectionView?.enclosingScrollView?.bounds.size {
//            return NSMakeSize(max(size.width, contentSize.width), max(size.height, contentSize.height))
//        }
//        return contentSize
//    }

}

class CollectionViewFlowLayout: NSCollectionViewFlowLayout, ItemsHolder {
    
    internal var contentSize = NSZeroSize
//    internal var layoutAttributes = [NSCollectionViewLayoutAttributes]()
    
    dynamic var iconSize: NSSize = NSMakeSize(64, 64) {
        willSet {
            willSetIconSize(newValue)
        }
        didSet {
//            itemSize = NSSize(width: 250, height: 450)
            didSetIconSize(iconSize)
        }
    }
    
//    override var itemSize: NSSize {
//        willSet {
//            willSetItemSize(newValue)
//        }
//        didSet {
//            didSetItemSize(itemSize)
//        }
//    }
    
    override var minimumInteritemSpacing: CGFloat {
        didSet {
            sectionInset = EdgeInsets(top: minimumLineSpacing, left: minimumInteritemSpacing, bottom: minimumLineSpacing, right: minimumInteritemSpacing)
        }
    }
    
    override var minimumLineSpacing: CGFloat {
        didSet {
            sectionInset = EdgeInsets(top: minimumLineSpacing, left: minimumInteritemSpacing, bottom: minimumLineSpacing, right: minimumInteritemSpacing)
        }
    }
    
    var textSize: CGFloat = NSFont.systemFontSize() {
        willSet {
            willSetTextSize(newValue)
        }
        didSet {
            didSetTextSize(textSize)
        }
    }
    
    override var collectionViewContentSize: NSSize {
        return contentSize
//        let size = super.collectionViewContentSize
//        print("view size \(size)")
//        return size
    }

    //        get {
//            return getContentSize()
////            if let size = collectionView?.enclosingScrollView?.bounds.size {
////                return NSMakeSize(max(size.width, contentSize.width), max(size.height, contentSize.height))
////            }
////            return contentSize
//        }
//    }
    
    override func prepare() {
        contentSize = super.collectionViewContentSize
    }

}

class CollectionViewLayout: NSCollectionViewLayout, ItemsHolder {
    
    dynamic var iconSize: NSSize = NSMakeSize(64, 64) {
        willSet {
            willSetIconSize(newValue)
//            collectionView?.visibleItems().forEach {
//                guard let objectItem = $0 as? ObjectItem else { return }
//                objectItem.updateSize(newValue)
//            }
        }
        didSet {
            didSetIconSize(iconSize)
//            itemSize = NSMakeSize(max(iconSize.width + (objectIconInset * 2), minimumObjectWidth), max(iconSize.height + objectIconOffset, minimumObjectHeight))
        }
    }
    
    var itemSize: NSSize = NSMakeSize(LayoutGeo.minimumObjectWidth, LayoutGeo.minimumObjectHeight) {
        willSet {
            willSetItemSize(newValue)
//            if let collectionView = collectionView as? CollectionView,
//                let delegate = collectionView.delegate as? CollectionViewLayoutDelegate {
//                delegate.collectionViewItemWillChangeSize(collectionView, layout: self, newValue: newValue)
//            }
        }
        didSet {
            didSetItemSize(itemSize)
//            invalidateLayout()
        }
    }
    
    var textSize: CGFloat = NSFont.systemFontSize() {
        willSet {
            willSetTextSize(newValue)
//            collectionView?.visibleItems().forEach {
//                guard let objectItem = $0 as? ObjectItem else { return }
//                objectItem.updateTextSize(newValue)
//            }
        }
        didSet {
            didSetTextSize(textSize)
//            invalidateLayout()
        }
    }
    
    var minimumLineSpacing: CGFloat = 10.0
    var minimumInteritemSpacing: CGFloat = 10.0
    
    internal var contentSize = NSZeroSize
    internal var layoutAttributes = [NSCollectionViewLayoutAttributes]()
    
//    override var collectionView: NSCollectionView? {
//        return super.collectionView as? CollectionView
//    }
    
//    var working = false
//    
//    func refresh() {
//        if working {
//            return
//        }
//        working = true
//        DispatchQueue.main.asyncAfter(deadline: DispatchTime(uptimeNanoseconds: 100)) {
//            self.invalidateLayout()
//            self.working = false
//        }
//    }
    
    override func prepare() {
//        doPrepare()
////        print("preparing")
        if let collectionView = collectionView as? CollectionView,
            let delegate = collectionView.delegate as? CollectionViewLayoutDelegate {
            
            layoutAttributes = delegate.layoutAttributesForCollectionView(collectionView, layout: self)
            
            let itemWidth = itemSize.width
            let itemHeight = itemSize.height
            contentSize = layoutAttributes.reduce(NSMakeSize(itemWidth, itemHeight)) {
                return NSMakeSize(max($0.width, $1.frame.origin.x + itemWidth),
                                  max($0.height, $1.frame.origin.y + itemHeight))
            }
            
        }
    }
    
    func getContentSize() -> NSSize {
        if let size = collectionView?.enclosingScrollView?.bounds.size {
            return NSMakeSize(max(size.width, contentSize.width), max(size.height, contentSize.height))
        }
        return contentSize
    }
    
    override var collectionViewContentSize: NSSize {
        get {
            return getContentSize()
        }
    }
    
    override func layoutAttributesForElements(in rect: NSRect) -> [NSCollectionViewLayoutAttributes] {
        
        return layoutAttributes.filter {
            $0.frame.intersects(rect)
        }
        
//        if let collectionView = collectionView,
//            let delegate = collectionView.delegate as? CollectionViewLayoutDelegate {
//            return delegate.collectionView(collectionView, layout: self, layoutAttributesForElementsIn: rect)
//        }
//        return []
    }
    
    override func layoutAttributesForItem(at indexPath: IndexPath) -> NSCollectionViewLayoutAttributes? {
        guard !layoutAttributes.isEmpty else { return nil }
        
        return layoutAttributes[indexPath.item]
        
//        if let collectionView = collectionView,
//            let delegate = collectionView.delegate as? CollectionViewLayoutDelegate {
//            return delegate.collectionView(collectionView, layout: self, layoutAttributesForItemAt: indexPath)
//        }
//        return nil
    }
    
//    override func layoutAttributesForInterItemGap(before indexPath: IndexPath) -> NSCollectionViewLayoutAttributes? {
//        let attributes = NSCollectionViewLayoutAttributes(forInterItemGapBefore: indexPath)
//        attributes.frame = collectionView?.bounds ?? NSZeroRect
//        return attributes
//    }
    
    override func layoutAttributesForDropTarget(at pointInCollectionView: NSPoint) -> NSCollectionViewLayoutAttributes? {
        // crucial drop handling method, in our custom layout we allow drop anywhere in the collection view
        // make sure to have the bounds of the collection view handy
        guard let bounds = collectionView?.bounds else { return nil }
        
        // get a generic layout attributes for inter item gap object, we don't care which item is so pass the 0 index path
        let attributes = NSCollectionViewLayoutAttributes(forInterItemGapBefore: IndexPath(item: 0, section: 0))
        // set the frame of the attributes to the entire collection view surface
        attributes.frame = bounds
        
        return attributes
    }
    
//    override func layoutAttributesForSupplementaryView(ofKind elementKind: String, at indexPath: IndexPath) -> NSCollectionViewLayoutAttributes? {
//        <#code#>
//    }
//    
//    override func layoutAttributesForDecorationView(ofKind elementKind: String, at indexPath: IndexPath) -> NSCollectionViewLayoutAttributes? {
//        <#code#>
//    }
//    
//    override func shouldInvalidateLayout(forBoundsChange newBounds: NSRect) -> Bool {
//        <#code#>
//    }
    
}

/**
 A view handling custom background for the collection view.
 */
class CollectionBackgroundView: NSView {
    
    /**
     A var holding a view subclass that draws a focus ring.
     */
    var focusRing: FocusRing? {
        willSet {
            if let focusRing = newValue {
                addSubview(focusRing)
            } else {
                focusRing?.removeFromSuperview()
            }
        }
    }
    var hasDropFocus = false {
        didSet {
            needsDisplay = true
        }
    }
    
    func updateFocus() {
        if hasDropFocus {
            // draw blue focus ring
            let focusRing = self.focusRing ?? {
                // create the focus ring view if needed
                var frame = visibleRect
                frame.origin.x = 0.0 //+= 2.0
                frame.origin.y = 0.0
                frame.size.width += 1.0
                frame.size.height += 1.0
                let focusRing = FocusRing(frame: frame)
                self.focusRing = focusRing
                return focusRing
                }()
            
            focusRing.borderColor = NSColor.keyboardFocusIndicatorColor.withAlphaComponent(0.50) //alternateSelectedControlColor
            //blue.blended(withFraction: 0.35, of: .green)
            
        } else {
            focusRing?.borderColor = nil
        }
    }

    /**
     The image to be displayed on the background.
     */
    var image: NSImage? {
        didSet {
            needsDisplay = true
        }
    }
    
    /**
     The color to be displayed on the background.
     */
    var color: NSColor? {
        didSet {
            needsDisplay = true
        }
    }
    
    var messageText: MessageText? {
        willSet {
            guard let messageText = messageText else { return }
            
            messageText.removeFromSuperview()
            
        }
        didSet {
            guard let messageText = messageText else { return }

//            messageText.cell?.backgroundStyle = .raised
            
            addSubview(messageText)

            let layoutConstraint1 = NSLayoutConstraint(item: messageText,
                                                      attribute: .centerX,
                                                      relatedBy: .equal,
                                                      toItem: self,
                                                      attribute: .centerX,
                                                      multiplier: 1.0,
                                                      constant: 0)
            let layoutConstraint2 = NSLayoutConstraint(item: messageText,
                                                       attribute: .centerY,
                                                       relatedBy: .equal,
                                                       toItem: self,
                                                       attribute: .centerY,
                                                       multiplier: (7/6),
                                                       constant: 0)
            
            addConstraints([layoutConstraint1, layoutConstraint2])
            
        }
    }
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        if let color = color {
            // fill the background color
            color.set()
            NSBezierPath.fill(dirtyRect)
        }
        if let image = image {
            // move the origin of the pattern in the top left corner of the view
            let origin = NSMakePoint(NSMinX(frame), NSMaxY(frame))
            NSGraphicsContext.current()?.patternPhase = origin
            // fill the background with a pattern built with the image
            NSColor(patternImage: image).set()
            NSBezierPath.fill(dirtyRect)
        }
        updateFocus()
    }
    
//    override func updateLayer() {
//        guard let layer = layer else { return }
//        
//        if let color = color {
//            // fill the background color
//            layer.backgroundColor = color.cgColor
//        }
//        if let image = image {
//            // move the origin of the pattern in the top left corner of the view
//            let origin = NSMakePoint(NSMinX(frame), NSMaxY(frame))
////            layer.context?.patternPhase = origin
//            // fill the background with a pattern built with the image
////            layer.contents = NSColor(patternImage: image)
//            let subLayer = CALayer()
//            subLayer.frame = layer.bounds
//            subLayer.backgroundColor = NSColor(patternImage: image).cgColor
//            layer.addSublayer(subLayer)
//        }
//    }
    
}

class MessageText: NSTextField {
    
    override var attributedStringValue: NSAttributedString {
        didSet {
            setMessageLinks()
        }
    }
    
    override func resetCursorRects() {
        for (rect, _) in messageLinks {
            addCursorRect(rect, cursor: NSCursor.pointingHand())
        }
    }
    
    private var messageLinks = [(frame: NSRect, link: URL)]()
    
    private func setMessageLinks() {
        
        var linkRanges = [(range: NSRange, link: URL)]()
        attributedStringValue.enumerateAttribute(NSLinkAttributeName,
                                            in: NSMakeRange(0, attributedStringValue.length),
                                            options: []) { (value, range, stop) in
                                                if let link = value as? URL {
                                                    linkRanges.append((range, link))
                                                }
        }
        
        if linkRanges.isEmpty {
            return // nothing to see here
        }
        
        let layoutManager = NSLayoutManager()
        layoutManager.addTextContainer(NSTextContainer(containerSize: frame.size))
        let textStorage = NSTextStorage(attributedString: attributedStringValue)
        textStorage.addLayoutManager(layoutManager)
        
        guard let textContainer = layoutManager.textContainers.first else { return }
        
        messageLinks = linkRanges.map({ (linkRange: (range: NSRange, link: URL)) -> (frame: NSRect, link: URL) in
            // offset y by 10 pix to compensate misplacement, maybe due to some slight difference in text framing
            return (layoutManager.boundingRect(forGlyphRange: linkRange.range, in: textContainer).offsetBy(dx: 0.0, dy: 10.0), linkRange.link)
        })
        
    }
    
    func messageLink(at point: NSPoint) -> URL? {
        for (frame, link) in messageLinks {
            if frame.contains(point) {
                return link
            }
        }
        return nil
    }
    
    func interceptMouseDown(with event: NSEvent) -> Bool {
        let point = convert(event.locationInWindow, from: nil)
        if let _ = messageLink(at: point) {
            return true
        }
        return false
    }
    
    override func mouseUp(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if let link = messageLink(at: point) {
            NSWorkspace.shared().open(link)
        }
    }

}
