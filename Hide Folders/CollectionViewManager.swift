//
//  CollectionViewManager.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 07-05-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

/**
 The data source requirements for our Collection View manager.
 */
protocol CollectionViewManagerDataSource {
    // cannot use DraggableClass as Set<AnyHashable> is not friendly with protocols
    var objects: [HideFolder] { get }
}

/**
 A manager for our Collection View subclass, relieves much of the burden usually laid upon view controllers.
 */
class CollectionViewManager: NSObject {
    
    /**
     Keep our preference keys handy in this structure.
     */
    struct Key {
        static let layoutStyle = "LayoutStyle"
        static let sortKey = "SortKey"
        static let iconSize = "IconSize"
        static let textSize = "TextSize"
        static let gridSize = "GridSize"
        static let backgroundStyle = "BackgroundStyle"
        static let backgroundColor = "BackgroundColor"
        static let backgroundImage = "BackgroundImage"
    }
    
    /**
     The Collection View we're entitled to manage.
     */
    private let collectionView: CollectionView
    
    /**
     The data source providing our content.
     */
    private let dataSource: CollectionViewManagerDataSource
    
    init(collectionView: CollectionView, dataSource: CollectionViewManagerDataSource) {
        self.collectionView = collectionView
        self.dataSource = dataSource
    }
    
    /**
     The vertical grid space, we keep it equal to the horizontal space.
     */
    private var minimumLineSpacing: CGFloat {
        get {return collectionViewLayout.minimumLineSpacing }
        set {
            collectionViewLayout.minimumLineSpacing = floor(newValue)
            collectionViewLayout.minimumInteritemSpacing = floor(newValue)
        }
    }
    
    /**
     The horizontal grid space, we keep it equal to the vertical space.
     */
    private var minimumInteritemSpacing: CGFloat {
        get { return collectionViewLayout.minimumInteritemSpacing }
        set {
            collectionViewLayout.minimumInteritemSpacing = floor(newValue)
            collectionViewLayout.minimumLineSpacing = floor(newValue)
        }
    }
    
    // MARK: - public vars
    
    /**
     The layout manager of our Collection View, exposed as an Items Holder.
     */
    var collectionViewLayout: ItemsHolder {
        return collectionView.collectionViewLayout as! ItemsHolder
    }
    
    /**
     The size at which we want to display the icons of our content items.
     */
    @objc dynamic var iconSize: Double {
        get {
            return SizeToDoubleTransformer().transformedValue(collectionViewLayout.iconSize) as! Double
        }
        set {
            collectionViewLayout.iconSize = SizeToDoubleTransformer().reverseTransformedValue(newValue) as! NSSize
        }
    }
    
    /**
     Read only computed var to obtain the full size of a collection view item, which can include icon, label and border.
     */
    private var itemSize: NSSize {
        // fall back to a default size of 50, 50
        return collectionViewLayout.itemSize
    }
 
    /**
     The spacing between items, exposed as a Double.
     */
    @objc var gridSize: Double {
        get {
            return Double(minimumInteritemSpacing)
        }
        set {
            minimumInteritemSpacing = CGFloat(floor(newValue))
        }
    }
    
    /**
     Size of item label text font.
     */
    var textSize: CGFloat {
        get {
            return collectionViewLayout.textSize
        }
        set {
            collectionViewLayout.textSize = newValue
        }
    }
    
    /**
     Convenience var for binding to an indexed representation of size values.
     */
    @objc var textSizeIndex: UInt {
        get {
            // make sure to never go below zero
            return UInt(max(Int(textSize) - 10, 0))
        }
        set {
            // this implies text size will never be set lower than 10 here
            textSize = CGFloat(newValue + 10)
        }
    }
    
    /**
     The style of our collection view, currently supported styles are:
     
     free position
     
     snap to grid
     
     ordered
     */
    var layoutStyle: CollectionView.LayoutStyle {
        get {
            return collectionView.layoutStyle
        }
        set {
            collectionView.layoutStyle = newValue
        }
    }
    
    /**
     The background view of the Collection view, it is a custom view managing a message when collection has no content.
     */
    var backgroundView: CollectionBackgroundView? {
        get { return collectionView.backgroundView as? CollectionBackgroundView }
        set { collectionView.backgroundView = newValue }
    }
    
    /**
     The background style of the Collection view, currently supported styles are:
     
     White
     
     Colored
     
     Image
     
     Colored + Image
     
     */
    var backgroundStyle: CollectionView.CollectionBackgroundStyle {
        get { return collectionView.backgroundStyle }
        set { collectionView.backgroundStyle = newValue }
    }
    
    /**
     The color of the background.
     */
    var backgroundColor: NSColor {
        get { return collectionView.backgroundColor }
        set { collectionView.backgroundColor = newValue }
    }
   
    /**
     The image in the background.
     */
    var backgroundImage: NSImage? {
        get { return collectionView.backgroundImage }
        set { collectionView.backgroundImage = newValue }
    }
    
    /**
     The message to display when Collection has no content items.
     */
    var backgroundMessage: MessageText? {
        get { return backgroundView?.messageText }
        set { backgroundView?.messageText = newValue }
    }
    
    // MARK: - private methods
    
    /**
     Private helper to get a reference to the Collection View Item representing the passed object.
     - parameter object
     The object we need a collection view reference for.
     - returns
     A pair containing the Collection View Item representing the passed object and its index path.
     */
    func collectionViewItemReference(for object: HideFolder) -> (item: NSCollectionViewItem, indexPath: IndexPath)? {
        guard  let index = dataSource.objects.firstIndex(of: object) else { return nil }
        
        let indexPath = IndexPath(item: index, section: 0)
        
        guard let item = collectionView.item(at: indexPath) else { return nil }
        
        return (item, indexPath)
        
    }
    
    /**
     Private helper to get a set of index paths representing the passed objects.
     - parameter objects
     An array of objects we need a an index path for.
     - returns
     A set containing the index paths representing the passed objects.
     */
   private func indexPathsFromObjects(_ objects: [HideFolder]) -> Set<IndexPath> {
        let indexPathsArray: [IndexPath] = objects.compactMap {
            if let index = dataSource.objects.firstIndex(of: $0) {
                return IndexPath(item: index, section: 0)
            }
            return nil
        }
        return NSSet(collectionViewIndexPaths: indexPathsArray) as! Set<IndexPath>
    }

    // MARK: - public methods
    
    /**
     Set up the Collection View with preference settings.
     */
    func loadPrefs() {
        // register user defaults
        let defaults = [Key.iconSize: 100.0,
                        Key.textSize: NSFont.systemFontSize,
                        Key.gridSize: 10.0] as [String : Any]

        let userDefaults = UserDefaults.standard
        userDefaults.register(defaults: defaults)
        
        let iconSize = userDefaults.double(forKey: Key.iconSize)
        self.iconSize = iconSize
 
        let textSize = userDefaults.integer(forKey: Key.textSize)
        self.textSize = CGFloat(textSize)

        let gridSize = userDefaults.double(forKey: Key.gridSize)
        self.gridSize = gridSize 
        
        if let colorData = userDefaults.value(forKey: Key.backgroundColor) as? Data,
           let color = {
            if #available(macOS 10.13, *) {
                return try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSColor.self, from: colorData)
            } else {
                return try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(colorData) as? NSColor
            }
        }() {
//            NSKeyedUnarchiver.unarchiveObject(with: colorData) as? NSColor {
            backgroundColor = color
        }
        
        let backgroundImageUrl = applicationDocumentsDirectory.appendingPathComponent("\(Key.backgroundImage).tif")
        
        if let image = NSImage(contentsOf: backgroundImageUrl) {
            backgroundImage = image
        }
        
        if let style = CollectionView.CollectionBackgroundStyle(rawValue: userDefaults.integer(forKey: Key.backgroundStyle)) {
            backgroundStyle = style
        }
        
        if let style = CollectionView.LayoutStyle(userDefaults.integer(forKey: Key.layoutStyle),
                                                  sortKey: userDefaults.string(forKey: Key.sortKey)) {
            layoutStyle = style
        }
    }
   
    /**
     Save the Collection View settings to preferences.
     */
    func savePrefs() {
        let userDefaults = UserDefaults.standard
        userDefaults.set(layoutStyle.integerRepresentation, forKey: Key.layoutStyle)
        userDefaults.set(layoutStyle.sortKey, forKey: Key.sortKey)
        userDefaults.set(iconSize, forKey: Key.iconSize)
        userDefaults.set(Int(textSize), forKey: Key.textSize)
        userDefaults.set(gridSize, forKey: Key.gridSize)
        userDefaults.set(backgroundStyle.rawValue, forKey: Key.backgroundStyle)
        if let colorData = {
            if #available(macOS 10.13, *) {
                return try? NSKeyedArchiver.archivedData(withRootObject: backgroundColor,
                                                         requiringSecureCoding: true)
            } else {
                return NSKeyedArchiver.archivedData(withRootObject: backgroundColor)
            }
        }() {
            userDefaults.set(colorData, forKey: Key.backgroundColor)
        }
//                         archivedData(withRootObject: backgroundColor), forKey: Key.backgroundColor)
        if let image = backgroundImage {
            let backgroundImageUrl = applicationDocumentsDirectory.appendingPathComponent("\(Key.backgroundImage).tif")
            try? image.tiffRepresentation?.write(to: backgroundImageUrl)
        }
    }
    
    /**
     Retrieve a point that can be used as the origin of a Collection View item positioned at a free slot in the grid.
     - parameter origin
     An optional starting point to begin the free slot hunt.
     - parameter items
     A set of items that we want to exclude from occupied slots list, tipically because they're partecipating in a drag and they will be repositioned soon.
     - returns
     The origin grid point of a free slot. It will be nearest to the passed origin, if one was specified.
     */
    func freeSlotLocation(preferredOrigin origin: NSPoint? = nil, for items: Set<AnyHashable> = Set<AnyHashable>()) -> NSPoint {
        
        // compute the size of a free slot
        let size = itemSize
        let slotSize = NSSize(width: size.width + (minimumInteritemSpacing * 2), height: size.height + (minimumLineSpacing * 2))
        
        /**
          Internal helper to compute a slot from an item rect.
         - parameter rect
         The rect of an item.
         */
        func slotForRect(_ rect: NSRect) -> NSRect {
            return rect.insetBy(dx: -minimumInteritemSpacing, dy: -minimumLineSpacing)
        }
        
        /**
         Internal helper to compute an item rect from a slot.
         - parameter slot
         The rect of slot.
         */
        func rectFromSlot(_ slot: NSRect) -> NSRect {
            return slot.insetBy(dx: minimumInteritemSpacing, dy: minimumLineSpacing)
        }
        
        /**
         Internal helper to compute a slot from an item.
         - parameter item
         The item we want the slot from, if nil returns the first slot in the Collection View.
         */
        func slotForItem(_ item: Draggable?) -> NSRect {
            var x = CGFloat(0)
            var y = CGFloat(0)
            if let item = item {
                x = item.origin.x - minimumInteritemSpacing
                y = item.origin.y - minimumLineSpacing
            }
            return NSRect(x: x, y: y, width: slotSize.width, height: slotSize.height)
        }
        
        /**
         Internal helper to find the grid origin nearest to the passed point.
         - parameter point
         The reference point we want the nearest grid origin for.
         */
        func nearestGridPoint(from point: NSPoint) -> NSPoint {
            // compute the remainder dividing passed point coordinates by slot width and height
            let remainderX = point.x.truncatingRemainder(dividingBy: slotSize.width)
            let remainderY = point.y.truncatingRemainder(dividingBy: slotSize.height)
            
            // subtract the remainder from point coordinates to get to nearest grid point, this implementation will always prefer aligning to nearest left and top
            let nearestX = point.x - remainderX
            let nearestY = point.y - remainderY
            
            return NSPoint(x: nearestX, y: nearestY)
        }
        
        /**
         Internal helper to verify if the passed slot is not occupied by any of the rects in the passed list.
         - parameter slot
         The slot rect we want to check.
         - parameter rects
         An array of rects that we don't want to overlap.
         - returns
         True if the slot rect does not overlap any of the passed rects, false otherwise.
         */
        func isAvailable(slot: NSRect, in rects: [NSRect]) -> Bool {
            for rect in rects {
                if slot.intersects(rect) {
                    return false
                }
            }
            return true
        }
        
        // start getting the first slot in our grid
        var slot = slotForItem(nil)
        
        if let origin = origin {
            // got a preferred start point, get the nearest grid point to it
            slot.origin = nearestGridPoint(from: origin)
        }
        
        // get an array of rects occupied by the items in our content, purging from the list the ones passed in the items parameter.
        let rects = dataSource.objects.compactMap { items.contains($0) ? nil : slotForItem($0) }.sorted { (rect1, rect2) -> Bool in
            // sort the rects array from top left to bottom right.
            if rect1.minX < rect2.minX {
                return rect1.minY < rect2.midY
            }
            return false
        }
        
        // go hunting for a free slot
        while !isAvailable(slot: slot, in: rects) {
            // go to next slot to the right
            slot.origin.x += slot.width
            if slot.origin.x + slot.width > collectionView.bounds.width {
                // we're outside the horizontal bounds, return to first left point
                slot.origin.x = 0
                // but go to next slot downward
                slot.origin.y += slot.height
            }
        }
        
        return rectFromSlot(slot).origin
        
    }
    
    /**
     Adjust the z order of the passed item so that it will be the highest.
     - parameter object
     The item to bring in front of all others.
     */
    func bringObjectToFront(_ object: HideFolder) {
        for draggable in dataSource.objects {
            if draggable !== object {
                // decrement the z index of any item that is not the one we want to put in front
                draggable.zIndex = max(0, draggable.zIndex - 1)
            }
        }
        // set the z index of the passed item to tha highest possible value
        object.zIndex = dataSource.objects.count - 1
    }
    
    /**
     Adjust the z order of the passed items so that it will be the highest.
     - parameter objects
     The items to bring in front of all others.
     */
    func bringObjectsToFront(_ objects: [HideFolder]) {
        let sourceObjects = dataSource.objects
        for draggable in sourceObjects {
            if !objects.contains(draggable) {
                // decrement the z index of any item that is not the one we want to put in front
                draggable.zIndex = max(0, draggable.zIndex - 1)
            }
        }
        // set the z index of the passed items to tha highest possible value
        let count = sourceObjects.count - 1
        for (i, object) in objects.enumerated() {
            object.zIndex = count - i
        }
    }
    
    /**
     Move a point coordinates by an offset described by another point.
     - parameter origin
     The point whose coordinates we want to move.
     - parameter offset
     The point describing how much the origin must be moved.
     - returns 
     The origin point offset by offset.x, offset.y.
     */
    func offsetOrigin(_ origin: NSPoint, offset: NSPoint) -> NSPoint {
        return NSMakePoint(max(0, origin.x + offset.x), max(0, origin.y - offset.y))
    }
    
    /**
     Move the passed objects by the passed offset.
     - parameter objects
     The items we want to move.
     - parameter offset
     The point describing how much each item must be moved.
     */
    func offsetObjects(_ objects: [HideFolder], offset: NSPoint) {
        // jump some hoops here, give up draggable protocol
//        var objectsSet = Set(objects) //.flatMap { $0 as? AnyHashable })
        
        // move all items origin by the passed offset
        for object in objects {
            let origin = offsetOrigin(object.origin, offset: offset)
            object.origin = origin
        }
        collectionView.collectionViewLayout?.invalidateLayout()
    }
    
    /**
     Align passed objects to the grid of the Collection View.
     - parameter objects
     An array of objects to align.
     - parameter preferredOrigin
     An optional starting point where to begin the alignment.
     */
    func alignObjects(_ objects: [HideFolder], preferredOrigin origin: NSPoint?) {
        // jump some hoops here, removed draggable protocol support
        var objectsSet = Set(objects) //.flatMap { $0 as? AnyHashable })
        
        for object in objects {
            object.origin = freeSlotLocation(preferredOrigin: origin, for: objectsSet)
            // do the hashable dance
//            if let object = object as? AnyHashable {
                objectsSet.remove(object)
//            }
            // get the Collection View item referencing this object, ignore its index path
            if let (item, _) = collectionViewItemReference(for: object) {
                // animate it in place
                item.view.animator().setFrameOrigin(object.origin)
            }
        }
        // refresh the layout
        self.collectionView.collectionViewLayout?.invalidateLayout()
       
    }
    
    /**
     Select the Collection View items at the passed index paths.
     - parameter indexPaths
     An array of index paths of the items we want to select.
     */
    func selectItems(at indexPaths: Set<IndexPath>, scrollToSelected: Bool = false) {
        // select the items
        collectionView.selectionIndexPaths = indexPaths
        // check if the Collection View is being drawn
        if scrollToSelected {
            scrollToItems(at: indexPaths)
        }
//            collectionView.canDraw,
//            !indexPaths.isSubset(of: collectionView.indexPathsForVisibleItems()) {
//            // try to scroll to make them visible
//            DispatchQueue.main.async {
//                // count the Collection View items, bail out if none is found
//                guard let count = self.collectionView.dataSource?.collectionView(self.collectionView, numberOfItemsInSection: 0) else { return }
//                // since we're in a deferred thread, ensure index paths are still valid
//                let indexPaths = Set(indexPaths.filter { $0.item < count })
//                // do the scroll
//                self.collectionView.scrollToItems(at: indexPaths, scrollPosition: .top)
//            }
//        }
    }
    
    func scrollToSelected() {
        scrollToItems(at: collectionView.selectionIndexPaths)
    }
    
    func scrollToItems(at indexPaths: Set<IndexPath>) {
        if !collectionView.isHiddenOrHasHiddenAncestor {
            // try to scroll to make them visible
            DispatchQueue.main.async {
                // count the Collection View items, bail out if none is found
                guard let count = self.collectionView.dataSource?.collectionView(self.collectionView, numberOfItemsInSection: 0) else { return }
                // since we're in a deferred thread, ensure index paths are still valid
                let indexPaths = Set(indexPaths.filter { $0.item < count })
                // do the scroll
                self.collectionView.scrollToItems(at: indexPaths, scrollPosition: .top)
            }
        }
    }
    
    /**
     Insert the Collection View items at the passed index paths.
     - parameter indexPaths
     An array of index paths of the items we want to insert.
     */
    func insertItems(at indexPaths: Set<IndexPath>) {
        // animate the insertion
        collectionView.animator().insertItems(at: indexPaths)
    }
    
    /**
     Insert the Collection View items representing the passed objects.
     - parameter objects
     An array of Hide Folder objects we want to insert.
     */
    func insertObjects(_ objects: [HideFolder]) {
        // do the insertion
        insertItems(at: indexPathsFromObjects(objects))
    }

    /**
     Delete the Collection View items representing the passed objects.
     - parameter indexPaths
     An array of index paths of the items we want to delete.
     */
    func deleteItems(at indexPaths: Set<IndexPath>) {
        // animate the deletion
        collectionView.animator().deleteItems(at: indexPaths)
    }
    
    /**
     Delete the Collection View items representing the passed objects.
     - parameter objects
     An array of Hide Folder objects we want to delete.
     */
    func deleteObjects(_ objects: [HideFolder]) {
        deleteItems(at: indexPathsFromObjects(objects))
    }

}
