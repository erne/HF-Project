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
    func hash(into hasher: inout Hasher) {
        hasher.combine(integerRepresentation)
    }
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
    enum CollectionBackgroundStyle: Int {
        case defaultStyle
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
        get {
            return collectionBackgroundView?.focusRing
        }
        set {
            collectionBackgroundView?.focusRing = newValue
        }
    }
    
    /**
     Track if the view is being dropped on.
     */
    var hasDropFocus = false {
        didSet {
            collectionBackgroundView?.hasDropFocus = hasDropFocus
        }
    }
    
    /**
     The background color.
     */
    var backgroundColor: NSColor = .white {
        didSet {
            if backgroundStyle == .color,
                let collectionBackgroundView = collectionBackgroundView {
                backgroundColors = [backgroundColor]
                collectionBackgroundView.color = backgroundColor
            }
        }
    }
    
    /**
     The background image.
     */
    var backgroundImage: NSImage? = nil {
        didSet {
            if backgroundStyle == .image ,
                let collectionBackgroundView = collectionBackgroundView {
                collectionBackgroundView.image = backgroundImage
            }
        }
    }
    
    /**
     The background style.
     */
    var backgroundStyle = CollectionBackgroundStyle.defaultStyle {
        didSet {
            guard let collectionBackgroundView = collectionBackgroundView else { return }
            switch backgroundStyle {
            case .defaultStyle:
                backgroundColors = [.controlBackgroundColor]
                collectionBackgroundView.color = .controlBackgroundColor
                collectionBackgroundView.image = nil
            case .color:
                backgroundColors = [backgroundColor]
                collectionBackgroundView.color = backgroundColor
                collectionBackgroundView.image = nil
            case .image:
                backgroundColors = [.white]
                collectionBackgroundView.color = .controlBackgroundColor
                collectionBackgroundView.image = backgroundImage
            case .colorImage:
                backgroundColors = [backgroundColor]
                collectionBackgroundView.color = backgroundColor
                collectionBackgroundView.image = backgroundImage
            }
            if oldValue == .defaultStyle ||
                backgroundStyle == .defaultStyle {
                visibleItems().forEach {
                    guard let objectItem = $0 as? ObjectItem else { return }
                    objectItem.updateLabel()
                }
            }
            needsDisplay = true
        }
    }
    
    /**
     The layout style.
     */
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

                if let currentLayout = collectionViewLayout as? ItemsHolder,
                    let newLayout = layout as? ItemsHolder {
                    // update new layout settings with current ones
                    newLayout.iconSize = currentLayout.iconSize
                    newLayout.textSize = currentLayout.textSize
                    newLayout.minimumInteritemSpacing = currentLayout.minimumInteritemSpacing
                    newLayout.minimumLineSpacing = currentLayout.minimumLineSpacing
                }

                DispatchQueue.main.async {
                    // animate layout switch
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
        collectionBackgroundView.color = .white
        backgroundView = collectionBackgroundView
        
    }
    
    override func mouseDown(with event: NSEvent) {
        if let backgroundMessage = (backgroundView as? CollectionBackgroundView)?.messageText,
            !backgroundMessage.isHidden,
            backgroundMessage.interceptMouseDown(with: event) {
            // background message intercepted the mouse down
            return
        }
        // call default super implementation
        super.mouseDown(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        if let backgroundMessage = (backgroundView as? CollectionBackgroundView)?.messageText,
            !backgroundMessage.isHidden,
            backgroundMessage.interceptMouseUp(with: event) {
            // background message intercepted the mouse up
            return
        }
        // call default super implementation
        super.mouseUp(with: event)
    }
    
    override func setFrameSize(_ newSize: NSSize) {
        
        switch layoutStyle {
        case .free, .grid:
            // free and grid styles allow width larger than container scroll view width
            let size = collectionViewLayout?.collectionViewContentSize ?? newSize
            super.setFrameSize(size)
            if let scrollView = enclosingScrollView {
                // free and grid styles allow horizontal scrolling
                scrollView.hasHorizontalScroller = size.width > scrollView.frame.width
            }

        default:
            // just call super default implementation
            super.setFrameSize(newSize)
        }
        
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
            // dragging is from Finder, draw a focus ring
            hasDropFocus = true
        }
        return operation
    }
    
    override func draggingExited(_ sender: NSDraggingInfo?) {
        // clear focus ring, if any
        hasDropFocus = false
        return super.draggingExited(sender)
    }
 
    override func draggingEnded(_ sender: NSDraggingInfo?) {
        // reset focus props
        focusRing = nil
        hasDropFocus = false
    }
    
    func doubleClicked(_ item: NSCollectionViewItem, with event: NSEvent) {
        if let indexPath = indexPath(for: item) {
            // defer double click handling to the delegate
            (delegate as? CollectionViewDelegate)?.collectionView(self, doubleClickedItemAt: indexPath, with: event)
        }
    }
    
    // MARK: Keydown delete handler protocol
    
    #if TARGET_INTERFACE_BUILDER
    // workaround to allow the setting of this prop from interface builder, which requires less strict typing
    @objc @IBOutlet open weak var deleteDelegate: AnyObject?
    #else
    // make sure the prop gets properly typed
    @objc open weak var deleteDelegate: DeleteDelegate?
    #endif
 
    override func keyDown(with event: NSEvent) {
        if handleDeleteKeydown(with: event) {
            return
        }
        super.keyDown(with: event)
    }
    
}

/**
 A specialized view to draw a focus ring.
 */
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

/**
 Defining requirements for an items container.
 */
protocol ItemsHolder: AnyObject {
    var iconSize: NSSize { get set }
    var itemSize: NSSize { get set }
    var textSize: CGFloat { get set }
    var minimumLineSpacing: CGFloat { get set }
    var minimumInteritemSpacing: CGFloat { get set }
}

/**
 Constants for layout geometry.
 */
struct LayoutGeo {
    static let minimumIconSize = 16
    static let maximumIconSize = 512
    static let minimumObjectWidth = CGFloat(166)
    static let minimumObjectHeight = CGFloat(60)
    static let objectLabelHeight = CGFloat(44.0)
    static let objectIconInset = CGFloat(6)
    static let objectIconOffset = (objectIconInset * 2) + objectLabelHeight + 4
}

extension ItemsHolder where Self: NSCollectionViewLayout {
    
    /**
     Handle item icon resizing.
     - parameter iconSize
     The new icon size.
     */
    func willSetIconSize(_ iconSize: NSSize) {
        collectionView?.visibleItems().forEach {
            guard let objectItem = $0 as? ObjectItem else { return }
            // update the icon size for every item
            objectItem.updateIconSize(iconSize)
        }
    }
    
    /**
     Handle item icon resizing.
     - parameter iconSize
     The new icon size.
     */
    func didSetIconSize(_ size: NSSize) {
        // compute the new item size for layout
        itemSize = NSMakeSize(max(floor(iconSize.width + (LayoutGeo.objectIconInset * 2)), LayoutGeo.minimumObjectWidth), max(floor(iconSize.height + LayoutGeo.objectIconOffset), LayoutGeo.minimumObjectHeight))
    }
 
    /**
     Handle item resizing.
     - parameter itemSize
     The new item size.
     */
    func willSetItemSize(_ itemSize: NSSize) {
        // notify the layput delegate
        if let collectionView = collectionView as? CollectionView,
            let delegate = collectionView.delegate as? CollectionViewLayoutDelegate {
            delegate.collectionViewItemWillChangeSize(collectionView, layout: self, newValue: itemSize)
        }
    }
    
    /**
     Handle item resizing.
     - parameter itemSize
     The new item size.
     */
    func didSetItemSize(_ itemSize: NSSize) {
        // refresh layout
        invalidateLayout()
    }
    
    /**
     Handle item text resizing.
     - parameter textSize
     The new text size.
     */
    func willSetTextSize(_ textSize: CGFloat) {
        collectionView?.visibleItems().forEach {
            guard let objectItem = $0 as? ObjectItem else { return }
            // update the text size for every item
            objectItem.updateTextSize(textSize)
        }
    }
    
    /**
     Handle item text resizing.
     - parameter textSize
     The new text size.
     */
    func didSetTextSize(_ textSize: CGFloat) {
        // refresh layout
        invalidateLayout()
    }

}

/**
 Custom flow layout.
 */
class CollectionViewFlowLayout: NSCollectionViewFlowLayout, ItemsHolder {
    
    /**
     Cache the content size, init with the default value, will be set by prepare func.
     */
    internal var contentSize = NSZeroSize
    
    /**
     The size for items icon.
     */
    @objc dynamic var iconSize: NSSize = NSMakeSize(64, 64) {
        willSet {
            willSetIconSize(newValue)
        }
        didSet {
            didSetIconSize(iconSize)
        }
    }
    
    override var minimumInteritemSpacing: CGFloat {
        didSet {
            // update insets
            sectionInset = NSEdgeInsets(top: minimumLineSpacing, left: minimumInteritemSpacing, bottom: minimumLineSpacing, right: minimumInteritemSpacing)
        }
    }
    
    override var minimumLineSpacing: CGFloat {
        didSet {
            // update inset
            sectionInset = NSEdgeInsets(top: minimumLineSpacing, left: minimumInteritemSpacing, bottom: minimumLineSpacing, right: minimumInteritemSpacing)
        }
    }
    
    /**
     The size for items label text.
     */
    var textSize: CGFloat = NSFont.systemFontSize {
        willSet {
            willSetTextSize(newValue)
        }
        didSet {
            didSetTextSize(textSize)
        }
    }
    
    override var collectionViewContentSize: NSSize {
        // return the cached size
        return contentSize
    }
    
    override func prepare() {
        // cache the computed content size
        contentSize = super.collectionViewContentSize
    }

}

/**
 Our custom free layout.
 */
class CollectionViewLayout: NSCollectionViewLayout, ItemsHolder {

    /**
     Cache the content size, init with the default value, will be set by prepare func.
     */
    internal var contentSize = NSZeroSize
    
    /**
     Cache the layout attributes, init with the default value, will be set by prepare func.
     */
    internal var layoutAttributes = [NSCollectionViewLayoutAttributes]()
    
    /**
     The size for items icon.
     */
    @objc dynamic var iconSize: NSSize = NSMakeSize(64, 64) {
        willSet {
            willSetIconSize(newValue)
        }
        didSet {
            didSetIconSize(iconSize)
        }
    }
    
    /**
     The size for items.
     */
    var itemSize: NSSize = NSMakeSize(LayoutGeo.minimumObjectWidth, LayoutGeo.minimumObjectHeight) {
        willSet {
            willSetItemSize(newValue)
        }
        didSet {
            didSetItemSize(itemSize)
        }
    }
    
    /**
     The size for items label text.
     */
    var textSize: CGFloat = NSFont.systemFontSize {
        willSet {
            willSetTextSize(newValue)
        }
        didSet {
            didSetTextSize(textSize)
        }
    }
    
    /**
     Spacing to handle the grid mode.
     */
    var minimumLineSpacing: CGFloat = 10.0
    /**
     Spacing to handle the grid mode.
     */
    var minimumInteritemSpacing: CGFloat = 10.0
    
    override func prepare() {

        if let collectionView = collectionView as? CollectionView,
            let delegate = collectionView.delegate as? CollectionViewLayoutDelegate {
            
            // get attributes from the delegate
            layoutAttributes = delegate.layoutAttributesForCollectionView(collectionView, layout: self)
            
            let itemWidth = itemSize.width
            let itemHeight = itemSize.height
            // compute and cache the content size
            contentSize = layoutAttributes.reduce(NSMakeSize(itemWidth, itemHeight)) {
                return NSMakeSize(max($0.width, $1.frame.origin.x + itemWidth),
                                  max($0.height, $1.frame.origin.y + itemHeight))
            }
            
        }
    }
    
    func getContentSize() -> NSSize {
        if let size = collectionView?.enclosingScrollView?.bounds.size {
            // return the larger between the enclosing scroll view and our intrinsic content size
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

    }
    
    override func layoutAttributesForItem(at indexPath: IndexPath) -> NSCollectionViewLayoutAttributes? {
        guard !layoutAttributes.isEmpty else { return nil }
        
        return layoutAttributes[indexPath.item]
        
    }
    
    override func layoutAttributesForDropTarget(at pointInCollectionView: NSPoint) -> NSCollectionViewLayoutAttributes? {
        // crucial drop handling method, in our custom layout we allow drop anywhere in the collection view
        // make sure to have the bounds of the collection view handy
        guard let bounds = collectionView?.bounds else { return nil }
        
        // get a generic layout attributes for inter item gap object, we don't care which item it is so pass the 0 index path
        let attributes = NSCollectionViewLayoutAttributes(forInterItemGapBefore: IndexPath(item: 0, section: 0))
        // set the frame of the attributes to the entire collection view surface
        attributes.frame = bounds
        
        return attributes
    }
    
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
    
    /**
     Track if the view is being dropped on.
     */
    var hasDropFocus = false {
        didSet {
            needsDisplay = true
        }
    }
    
    /**
     Update the focus ring.
     */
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
            
            focusRing.borderColor = NSColor.keyboardFocusIndicatorColor.withAlphaComponent(0.50)
            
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
    
    /**
     The message to be displayed on the background when no item is present.
     */
    var messageText: MessageText? {
        willSet {
            guard let messageText = messageText else { return }
            
            messageText.removeFromSuperview()
            
        }
        didSet {
            guard let messageText = messageText else { return }
            
            addSubview(messageText)

            // center the text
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
    
    override var mouseDownCanMoveWindow: Bool {
        false
    }
    
//    override func mouseDownCanMoveWindow() -> Bool {
//        false
//    }
    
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
            NSGraphicsContext.current?.patternPhase = origin
            // fill the background with a pattern built with the image
            NSColor(patternImage: image).set()
            NSBezierPath.fill(dirtyRect)
        }
        updateFocus()
    }
    
}

/**
 Text field subclass to handle links.
 */
class MessageText: NSTextField {
    
    override var attributedStringValue: NSAttributedString {
        didSet {
            // detect links in text
            setMessageLinks()
        }
    }
    
    override func resetCursorRects() {
        for (rect, _) in messageLinks {
            // install cursor rects for the links
            addCursorRect(rect, cursor: NSCursor.pointingHand)
        }
    }
    
    /**
     Store coordinates for detected links.
     */
    private var messageLinks = [(frame: NSRect, link: URL)]()
    
    /**
     Detect links in text.
     */
    private func setMessageLinks() {
        
        // store here string ranges for the links
        var linkRanges = [(range: NSRange, link: URL)]()
        attributedStringValue.enumerateAttribute(.link,
                                                 in: NSMakeRange(0, attributedStringValue.length),
                                                 options: []) { (value, range, stop) in
                                                    if let link = value as? URL {
                                                        // link detected, add it to array
                                                        linkRanges.append((range, link))
                                                    }
        }
        
        if linkRanges.isEmpty {
            return // nothing to see here
        }
        
        // build a text system
        let layoutManager = NSLayoutManager()
        layoutManager.addTextContainer(NSTextContainer(containerSize: frame.size))
        let textStorage = NSTextStorage(attributedString: attributedStringValue)
        textStorage.addLayoutManager(layoutManager)
        
        guard let textContainer = layoutManager.textContainers.first else { return }
        
        // compute and store the coordinates for the detected links
        messageLinks = linkRanges.map({ (linkRange: (range: NSRange, link: URL)) -> (frame: NSRect, link: URL) in
            // offset y by 10 pix to compensate misplacement, maybe due to some slight difference in text framing
            return (layoutManager.boundingRect(forGlyphRange: linkRange.range, in: textContainer).offsetBy(dx: 0.0, dy: 10.0), linkRange.link)
        })
        
    }
    
    /**
     Check if a link is present at the passed point.
     - parameter point
     The point to check for a link in the Text field coordinates.
     - returns
     The found link URL or nil if not found.
     */
    private func messageLink(at point: NSPoint) -> URL? {
        for (frame, link) in messageLinks {
            if frame.contains(point) {
                return link
            }
        }
        return nil
    }
    
    /**
     Check if the point contains a link and open it if found.
     - parameter point
     The point to check for a link in the Text field coordinates.
     - returns 
     True if link found and opened, false otherwise.
     */
    @discardableResult private func checkAndOpenLink(at point: NSPoint) -> Bool {
        if let link = messageLink(at: point) {
            NSWorkspace.shared.open(link)
            return true
        }
        return false
    }
    
    func interceptMouseDown(with event: NSEvent) -> Bool {
        let point = convert(event.locationInWindow, from: nil)
        if let _ = messageLink(at: point) {
            return true
        }
        return false
    }

    func interceptMouseUp(with event: NSEvent) -> Bool {
        let point = convert(event.locationInWindow, from: nil)
        return checkAndOpenLink(at: point)
    }

    override func mouseUp(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        checkAndOpenLink(at: point)
    }

}
