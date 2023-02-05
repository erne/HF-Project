//
//  ViewController.swift
//  Hide Folders
//
//  Created by Erne on 20-02-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 The root tab view controller. Holds the Core Data manager as represented object and manages our two view modes: Collection and List.
 */
class ViewController: NSTabViewController {
    
    /**
     Namespace for observable keys.
     */
    struct Key {
        static let viewModeTab = "ViewModeTab"
        static let fetched = "fetched"
    }
    
    /**
     Namespace for tab identifiers.
     */
    struct TabIdentifier {
        static let collection = "CollectionTab"
        static let list = "ListTab"
    }
    
    /**
     Context for observing our model array controller.
     */
    private var hideFoldersControllerChangeContext = 0
   
    /**
     The array controller handling our core data.
     */
    @objc @IBOutlet var hideFoldersController: HideFoldersController!

    /**
     Hook to the app delegate.
     */
    @objc var appDelegate: AppDelegate {
        return NSApp.delegate as! AppDelegate
    }
    
    /**
     The view controller managing the Collection View.
     */
    var collectionViewController: CollectionViewController {
        return tabViewItems.first(where: { ($0.identifier as! String) == TabIdentifier.collection })!.viewController as! CollectionViewController
    }
    
    /**
     The view controller managing the List View.
     */
   var listViewController: ListViewController {
        return tabViewItems.first(where: { ($0.identifier as! String) == TabIdentifier.list })!.viewController as! ListViewController
    }
    
    /**
     The represented object is a Core Data manager granting access to our data store.
     */
    override var representedObject: Any? {
        didSet {
            guard let _ = representedObject as? CoreDataManager else { fatalError("no valid core data") }
            // time to setup the array controller
            hideFoldersController.delegate = self
            hideFoldersController.managedObjectContext = managedObjectContext
        }
    }
    
    /**
     Our Hide Folder objects properly arranged.
     */
    var objects: [HideFolder] {
        return hideFoldersController.arrangedObjects as! [HideFolder]
    }
    
    /**
     Utility var to query if our data store has any object.
     */
    var hasObjects: Bool {
        return !objects.isEmpty
    }
    
    /**
     Utility var to control wether we should display a message on top of our views.
     */
    @objc var hideMessage: Bool {
        guard let _ = representedObject, fetched else { return true }  // force hiding the message
        return hasObjects
    }

    /**
     Utility var to access the Core Data manager, retrieved from the represented object.
     */
    var coreDataManager: CoreDataManager {
        guard let coreDataManager = representedObject as? CoreDataManager else {
            fatalError("not a valid setup, represented object is nil")
        }
        return coreDataManager
    }
    
    /**
     Utility var to access the Managed object context, retrieved from the Core Data manager.
     */
    var managedObjectContext: NSManagedObjectContext {
        return coreDataManager.managedObjectContext
    }
    
    /**
     The selected tab.
     */
    override var selectedTabViewItemIndex: Int {
        didSet {
            // update our defaults on set
            UserDefaults.standard.set(selectedTabViewItemIndex, forKey: Key.viewModeTab)
        }
    }

    /**
     We need to trigger observing of our message view hide setting when this property is set. Sort of an init event.
     */
    @objc fileprivate dynamic var fetched = false {
        willSet {
            willChangeValue(forKey: #keyPath(hideMessage))
        }
        didSet {
            didChangeValue(forKey: #keyPath(hideMessage))
            if #available(OSX 10.13, *) {
                forceRefresh()
            }
        }
    }

    /**
     Very dirty hack to force window refresh on High Sierra
     */
    private func forceRefresh() {
        var size = view.bounds.size
        size.height -= 1
        view.setFrameSize(size)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            size.height += 1
            self.view.setFrameSize(size)
        }
    }
    
    /**
     Take advantage of this hook to set ourself as the represented object of our managed tab views.
     */
    override func addTabViewItem(_ tabViewItem: NSTabViewItem) {
        tabViewItem.viewController?.representedObject = self
        super.addTabViewItem(tabViewItem)
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()

        let userDefaults = UserDefaults.standard
        // register defaults
        // not really needed since passed values are default, but future proof
        let defaults = [Key.viewModeTab: 0] as [String : Any]
        userDefaults.register(defaults: defaults)
        
        // select appropriate view
        let index = userDefaults.integer(forKey: Key.viewModeTab) // defaults to 0
        selectedTabViewItemIndex = index
    }
    
    // MARK: - Objects handling
    
    /**
     Get among the passed objects those that satisfy the passed hidden requirement.
     - parameter objects
     The Objects we want to filter.
     - parameter hidden
     If true only hidden objects will pass the filter, if false only the visible objects will.
     - returns
     An array of objects properly filtered.
     */
    private func filterHiddenFolders(_ objects: [HideFolder], hidden: Bool) -> [HideFolder] {
        return objects.compactMap { ($0.hidden == hidden) ? $0 : nil }
    }

    /**
     Get among the passed objects those that satisfy the passed resolved requirement.
     - parameter objects
     The Objects we want to filter.
     - parameter resolved
     If true only resolved objects will pass the filter, if false only the unresolved objects will.
     - returns
     An array of objects properly filtered.
     */
    private func filterResovedFolders(_ objects: [HideFolder], resolved: Bool) -> [HideFolder] {
        return objects.compactMap { ($0.resolved == resolved) ? $0 : nil }
    }

    /**
     Get among the selected objects those that satisfy the passed hidden requirement.
     - parameter hidden
     If true only hidden objects will pass the filter, if false only the visible objects will.
     - returns
     An array of objects satisfying the hidden requirement.
     */
    func selectedObjects(hidden: Bool? = nil) -> [HideFolder] {
        let objects = hideFoldersController.selectedObjects as! [HideFolder]
        if let hidden = hidden {
            return filterHiddenFolders(objects, hidden: hidden)
        } else {
            return objects
        }
    }
    
//    /**
//     Get among the passed objects those that are not resolved.
//     - parameter objects
//     The Objects we want to check.
//     - returns
//     An array of not resolved objects.
//     */
//    func unresolvedObjects(in objects: [HideFolder]) -> [HideFolder] {
//        return objects.flatMap { (hideFolder: HideFolder) -> HideFolder? in
//            return hideFolder.resolved ? nil : hideFolder
//        }
//    }
    
    /**
     Get a set of index paths representing the passed objects.
     - parameter objects
     The Objects we want the indexes for.
     - returns
     A set of Index paths representing the passed objects.
     */
    func indexPathsFromObjects(_ objects: [HideFolder]) -> Set<IndexPath> {
        let indexPathsArray: [IndexPath] = objects.compactMap {
            if let index = self.objects.firstIndex(of: $0) {
                return IndexPath(item: index, section: 0)
            }
            return nil
        }
        return NSSet(collectionViewIndexPaths: indexPathsArray) as! Set<IndexPath>
    }

    // MARK: - Geometry
    
    /**
     Get the first free slot in the Collection View or the nearest to the passed point, if not nil.
     - parameter origin
     Optional point of origin we want to find the nearest free spot for.
     - returns
     A point representing the origin the free spot.
     */
    func preferredItemLocation(preferredOrigin origin: NSPoint? = nil) -> NSPoint {
        return collectionViewController.collectionViewManager.freeSlotLocation(preferredOrigin: origin)
    }
    
    // MARK: - Password
    
    /**
     Toggle password protection.
     */
    @IBAction internal func toggleLock(_ sender: Any) {
        
        if appDelegate.passwordRequired {
            // remove password
            appDelegate.updatePassword(newPassword: nil)
        } else {
            if !appDelegate.isCool {
                // must be registered to set a password
                AlertManager.showAlert(for: .proFeature(.passwordProtection),
                                       in: view.window,
                                       completionHandler: Registration.proFeatureHandler)
                // make sure the check button is off
                if let lockButton = sender as? NSButton {
                    lockButton.state = .off
                }
                return
            }
            
            // call the password controller and let it do its job
            appDelegate.passwordController.setPassword(from: self) { password in
                // use the returned value (an optional String) to update our password setting
                self.appDelegate.updatePassword(newPassword: password)
            }
        }
        
        
        
    }
    
    // MARK: - Utilities
    
    /**
     Utility function to handle errors.
     - parameter errors
     An array of errors occurred while performing an action.
     - parameter action
     The action being performed when errors occurred.
     - parameter errorHandler
     An optional custom handler to override the default handling.
     */
    func handleErrors(_ errors: [SecretFolder.ItemError],
                      for action: Action,
                      delegate: NSAlertDelegate? = nil,
                      with errorHandler: (([SecretFolder.ItemError]) -> Void)? = nil) {
        if !errors.isEmpty {
            // some error to handle
            if let handler = errorHandler {
                // relinquish responsibility to the passed handler
                handler(errors)
            } else {
                // take charge
                let message = action.failedMessage(count: errors.count)
//                    AlertManager.composeFailedActionMessage(with: action, count: errors.count)
                
                let helpTeaser = (delegate == nil ? false : true)
                let info = AlertManager.composeDescription(with: errors, helpTeaser: helpTeaser)
                
                DispatchQueue.main.async {
                    AlertManager.showAlert(message: message, info: info, in: self.view.window, delegate: delegate)
                }
                
            }
        }
    }

    /**
     Utility function to make visible any passed hidden item and perform an action on them.
     - parameter items
     An array of items to process.
     - parameter action
     The action to be performed.
     */
    func showHidden(_ items: [HideFolder], andPerform action: Action) {
        // get an array of items not hidden
        var itemsToProcess = filterHiddenFolders(items, hidden: false)
        // get an array of hidden items
        let hiddenSelectedItems = filterHiddenFolders(items, hidden: true)
        
        // check if we need to make visible any hidden items
        if !hiddenSelectedItems.isEmpty {
            // init an array to hold errors
            var errors: [SecretFolder.ItemError] = []
            // make them visible
            self.setHidden(false, hideFolders: hiddenSelectedItems, errorHandler: { hideErrors in
                // store any error
                errors.append(contentsOf: hideErrors)
            }) { items in
                // add them to the items to process array
                itemsToProcess.append(contentsOf: items)
                // and process them all
                self.performUrlsAction(action, on: itemsToProcess, errors: errors, errorDelegate: self)
            }
        } else {
            // process them right away
            performUrlsAction(action, on: itemsToProcess, errorDelegate: self)
        }
        
    }
    
    /**
     Utility function to make visible any passed hidden item and perform a block on them.
     - parameter items
     An array of items to process.
     - parameter block
     The block to be executed, it takes two parameters: an array of Hide Folder objects and an array of Secret Folder errors.
     */
    func showHidden(_ items: [HideFolder], andPerform block: @escaping ([HideFolder], [SecretFolder.ItemError]) -> ()) {
        // init an array to hold errors
        var errors: [SecretFolder.ItemError] = []
        // get an array of items not hidden
        var itemsToProcess = filterHiddenFolders(items, hidden: false)
        // get an array of hidden items
        let hiddenSelectedItems = filterHiddenFolders(items, hidden: true)
        
        // check if we want to make visible any hidden items
        if !hiddenSelectedItems.isEmpty {
            
            // make them visible
            self.setHidden(false, hideFolders: hiddenSelectedItems, errorHandler: { hideErrors in
                // store any error
                errors.append(contentsOf: hideErrors)
            }) { items in
                // add them to the items to process array
                itemsToProcess.append(contentsOf: items)
                // and process them all
                block(itemsToProcess, errors)
            }
        } else {
            // process just visible ones
            block(itemsToProcess, errors)
        }
        
    }
    
    /**
     Utility function to perform an action on URLs representing the passed items.
     - parameter items
     An array of items to process.
     - parameter action
     The action to be performed.
     - parameter errors
     Propagate an array of errors already affecting the action, if any.
     */
    func performUrlsAction(_ action: Action, on items: [HideFolder],
                           errors: [SecretFolder.ItemError] = [],
                           errorDelegate: NSAlertDelegate? = nil) {
        
        var errors = errors
        let urls: [URL] = items.compactMap {
            do {
                // retrieve the file URLs of passed items
                return try $0.fileUrl()
            } catch let error as SecretFolder.ItemError {
                // URL not available, add to errors
                errors.append(error)
            } catch {
                // URL not available, add to errors
                errors.append(.other(error))
            }
            return nil
        }
        
        performUrlsAction(action, on: urls, errors: errors, errorDelegate: errorDelegate)
    }
    
    /**
     Utility function to perform an action on passed URLs.
     - parameter urls
     An array of URLs to process.
     - parameter action
     The action to be performed.
     - parameter errors
     Propagate an array of errors already affecting the action, if any.
     */
    func performUrlsAction(_ action: Action, on urls: [URL],
                           errors: [SecretFolder.ItemError] = [],
                           errorDelegate: NSAlertDelegate? = nil) {
        // make sure we got URLs to process and an appropriate action to perform on them
        guard let urlsAction = action.urlsAction else { return }
        
        if !urls.isEmpty {
            // OK, do it!
            urlsAction(urls)
        } else if errors.isEmpty {
            // no action but no real error either, just beep to complain a bit
            NSSound.beep()
        }
        
        // handle errors, if any
        handleErrors(errors, for: action, delegate: errorDelegate)
    }

    // MARK: - Add
    
    /**
     Add the passed URL objects to our store.
     - parameter urls
     An array of URL objects to store as Hide Folders.
     - parameter location
     The origin where the object will be displayed on a free grid Collection View.
     - parameter completionHandler
     An optional handler to be executed on completion, will receive an array of Hide Folder objects as parameter.
     - parameter errorHandler
     An optional error handler to be executed should some error be enocuntered while attempting to add the URLs, will receive an array of Secret Folder ItemError objects as parameter.
     */
    private func addUrls(_ urls: [URL],
                 at location: NSPoint,
                 with completionHandler: (([HideFolder]) -> Void)? = nil,
                 errorHandler: (([SecretFolder.ItemError]) -> Void)? = nil) {
        
        // init an array to hold eventual errors
        var errors: [SecretFolder.ItemError] = []
        
        /**
         Internal function to check if an URL is suitable for add.
         */
        func validUrl(_ url: URL) -> Bool {
            do {
                try SecretFolder.validateUrl(url, in: coreDataManager.managedObjectContext, preventDuplicates: true)
                // OK!
                return true
            } catch let error as SecretFolder.ItemError {
                // add error to the errors list
                errors.append(error)
                return false
            } catch {
                // add error to the errors list
                errors.append(SecretFolder.ItemError.other(error))
                return false
            }
        }
        
        // remove duplicate and invalid urls
        let allowedUrls = urls.filter {
            return validUrl($0)
        }
        
        if allowedUrls.isEmpty {
            // no URL to process, just handle the errors
            handleErrors(errors, for: .add, with: errorHandler)
            return
        }
        
        if !appDelegate.isCool {
            // check demo limits
            let allowedCount = Registration.maxItems - objects.count
            if allowedUrls.count > allowedCount {
                // the demo limit is reached, notify the user
                AlertManager.showAlert(for: .proFeature(.unlimitedItems),
                                       in: view.window,
                                       completionHandler: Registration.proFeatureHandler)
                return
            }
        }
        
        // let the Core Data manager perform the action passed as closure here
        coreDataManager.performUndoableAction(actionName: Action.add.localizedString()) { [weak self] in
            guard let myself = self else { return }
            
            // init an array to hold created objects
            var hideFolders = [HideFolder]()
            
            var zIndex = myself.objects.count
            
            var location = location //alignToGrid ? self.preferredItemLocation(preferredOrigin: location) : location
            for url in allowedUrls {
                do {
                    let hideFolder = try HideFolder(with: url, insertInto: myself.managedObjectContext)  //(in: self.managedObjectContext, with: url, preventDuplicates: false)
                    hideFolder.origin = location
                    hideFolder.zIndex = zIndex
                    // offset the location
                    location = location.applying(CGAffineTransform(translationX: 20.0, y: 20.0))
                    // increment zIndex
                    zIndex += 1
                    hideFolders.append(hideFolder)
                } catch let error as SecretFolder.ItemError {
                        errors.append(error)
                } catch {
                    errors.append(SecretFolder.ItemError.other(error))
                }
            }

            myself.handleErrors(errors, for: .add, with: errorHandler)
            
            completionHandler?(hideFolders)
            
        }
        
    }

    /**
     Show an open panel for the user to choose items to add.
     - parameter showHidden
     If true the open panel will allow to choose also hidden items.
     */
    func addItemsWithOpenPanel(showHidden: Bool) {
        guard let window = self.view.window else { return }

        // create the open panel
        let openPanel = NSOpenPanel()
        openPanel.allowsMultipleSelection = true
        openPanel.canChooseDirectories = true
        openPanel.resolvesAliases = true
        openPanel.showsHiddenFiles = showHidden
        
        openPanel.beginSheetModal(for: window) { response in
            if response == NSApplication.ModalResponse.OK {
                // user made a choice
                // get rid of the open panel here since we may want to display some other informative panel
                openPanel.orderOut(nil)
                
                // add the chosen URLs to our list
                if !openPanel.urls.isEmpty {
                    // guess an appropriate point
                    let dropPoint = self.preferredItemLocation()
                    
                    // add urls at dropped point
                    self.addUrls(openPanel.urls, at: dropPoint, alignToGrid: true)
                }
            }
        }
        
    }
    
    /**
     Add the passed URLs to our data store.
     - parameter urls
     The URL objects to add.
     - parameter location
     The preferred origin coordinates where start to display the added items in the collection view.
     - parameter alignToGrid
     If true the items will be positioned into available free slots in the collection view grid.
     - parameter completionHandler
     An optional block of code to be executed once all passed items have been added.
     */
    func addUrls(_ urls: [URL],
                 at location: NSPoint,
                 alignToGrid: Bool,
                 with completionHandler: (([HideFolder]) -> Void)? = nil) {
        
        // call private utility function
        addUrls(urls, at: location, with: { hideFolders in
            if !hideFolders.isEmpty {
                // got some HideFolder objects in the array
                self.coreDataManager.commitAndSave()
            }
            if let handler = completionHandler {
                // got an handler, hand control to it
                handler(hideFolders)
                
                if alignToGrid {
                    DispatchQueue.main.async {
                        self.collectionViewController.collectionViewManager.alignObjects(hideFolders, preferredOrigin: NSZeroPoint)
                    }
                }

            } else {
                // take charge
                DispatchQueue.main.async {
                    
                    // just rearrange our objects to refresh the display
                    self.hideFoldersController.rearrangeObjects()
                    
                    self.hideFoldersController.setSelectedObjects(hideFolders)
                    
                    if alignToGrid {
                        DispatchQueue.main.async {
                            self.collectionViewController.collectionViewManager.alignObjects(hideFolders, preferredOrigin: NSZeroPoint)
                        }
                    }
                    
                }
                
            }
        })

    }
    
    // MARK: - Remove
    
    /**
     Remove the objects currently selected from the store.
     - parameter removeHidden
     If true, ask no question and remove all selected, else perform a check to prevent deletion of hidden items.
     - parameter completionHandler
     An optional block to be performed after removing the items, passing the actually deleted objects.
     */
    func removeSelectedObjects(removeHidden: Bool = false, completionHandler: (([HideFolder]?) -> ())? = nil) {
        
        remove(objects: selectedObjects(), removeHidden: removeHidden, completionHandler: completionHandler)
        
    }
    
    func remove(objects: [HideFolder], removeHidden: Bool = false, completionHandler: (([HideFolder]?) -> ())? = nil) {
        // To perform this action we need to make sure the selected items are visible or not reachable
        var objectsToRemove = filterHiddenFolders(objects, hidden: false)
        let hiddenSelected = filterHiddenFolders(objects, hidden: true)
        
        if !hiddenSelected.isEmpty {
            if removeHidden {
                // trick to force remove invisible items
                objectsToRemove.append(contentsOf: hiddenSelected)
            } else {
                // true if all items we're trying to remove are hidden
                //                let allHidden = objectsToRemove.isEmpty
                
                // the hidden items that are not currently accessible
                let unresolvedHidden = filterResovedFolders(hiddenSelected, resolved: false)  //unresolvedObjects(in: hiddenSelected)
                
                if !unresolvedHidden.isEmpty {
                    // some items we're trying to remove are not currently accessible, ask the user how to proceed.
                    let issue = AlertManager.Issue.removingUnresolvedHidden(unresolvedHidden)
                    
                    DispatchQueue.main.async {
                        AlertManager.showAlert(for: issue, in: self.view.window, delegate: self) { result in
                            if result == .alertFirstButtonReturn {
                                // add the unresolved hidden to remove
                                objectsToRemove.append(contentsOf: unresolvedHidden)
                                // invoke the remove function and pass it the handler
                                self.removeObjects(objectsToRemove, completionHandler: completionHandler)
                            }
                            // should we remove anything if user clicked cancel? disabled here
//                            // invoke the remove function and pass it the handler
//                            self.removeObjects(objectsToRemove, completionHandler: completionHandler)
                        }
                    }
                    
                    return
                    
                } else {
                    
                    // notify the user that some of the selected items are hidden and couldn't be removed
                    handleErrors(hiddenSelected.map { SecretFolder.ItemError.hiddenGuard($0.name) }, for: .remove)
                    
                }
                
            }
            
        }
        
        if !objectsToRemove.isEmpty {
            // invoke the remove function and pass it the handler
            self.removeObjects(objectsToRemove, completionHandler: completionHandler)
        }
        
        
    }
    
    /**
     Remove the passed objects from the store
     - parameter objects
     The objects to remove.
     - parameter completionHandler
     An optional block to be performed after removing the items, passing the actually deleted objects.
     */
    func removeObjects(_ objects: [HideFolder], completionHandler: (([HideFolder]?) -> ())? = nil) {

        coreDataManager.performUndoableAction(actionName: Action.remove.localizedString()) { [weak self] in
            guard let mySelf = self else { return }
            mySelf.hideFoldersController.remove(contentsOf: objects)
            // call handler if any
            completionHandler?(objects)
        }

    }

    // MARK: - Show/Hide
    
    /**
     Fulfill the purpose of the app hiding or showing the passed items.
     - parameter value
     If true the passed items will be hidden, else will be shown.
     - parameter hideFolders
     The array of items to hide or show.
     - parameter completionHandler
     An optional block to be performed after processing the items, passing a set of index paths representing the deleted objects.
     */
    func setHidden(_ value: Bool, hideFolders: [HideFolder], errorHandler: (([SecretFolder.ItemError]) -> Void)? = nil, completionHandler: (([HideFolder]) -> Void)? = nil) {
        // perform only if some object was passed
        guard !hideFolders.isEmpty else { return }
        
        // undo
        let actionName = value ? Action.hide.localizedString() : Action.show.localizedString()
        coreDataManager.registerUndo(actionName: actionName, target: self) { (target) in
            target.setHidden(!value, hideFolders: hideFolders)
        }

        // init a var to store processed items
        var successfullyProcessedItems: [HideFolder] = []
        // init a var to store errors
        var errors: [SecretFolder.ItemError] = []
        
        managedObjectContext.perform {
            hideFolders.forEach {
                do {
                    // try to hide the item
                    try $0.setHidden(value, completionHandler: nil)
                    // success, add it to the processed items array
                    successfullyProcessedItems.append($0)
                } catch let error as SecretFolder.ItemError {
                    // failure, append to errors
                    errors.append(error)
                } catch {
                    // failure, append to errors
                    errors.append(SecretFolder.ItemError.other(error))
                }
            }
            
            // handle errors, if any, pass ourself as delegate if no error handler has been passed
            let delegate: NSAlertDelegate? = (errorHandler == nil) ? self : nil
            self.handleErrors(errors, for: (value ? .hide : .show), delegate: delegate, with: errorHandler)
            
            // invoke the completion handler, if any
            completionHandler?(successfullyProcessedItems)

        }
        
        
    }
    
    // MARK: - Open

    /**
     Open the passed items with the appropriate app
     - parameter items
     The items to open.
     - parameter showHidden
     Optional flag to make visible the items that are hidden in order to open them.
     */
    func open(_ items: [HideFolder], showHidden: Bool = false) {
        
        if showHidden {
            self.showHidden(items, andPerform: .open)
        } else {
            // open only visible ones
            performUrlsAction(.open, on: filterHiddenFolders(items, hidden: false), errorDelegate: self)
        }

    }
    
    /**
     Open the selected items using user default preference to make visible any hidden one.
     */
    func openSelectedObjects() {
        open(selectedObjects(), showHidden: Preferences.makeItemsVisibleAtDoubleClick) //UserDefaults.standard.bool(forKey: Preferences.Key.makeItemsVisibleAtDoubleClick))
    }
    
    // MARK: - Reveal
    
    /**
     Reveal the passed items in the Finder
     - parameter items
     The items to reveal.
     - parameter showHidden
     Optional flag to make visible the items that are hidden in order to reveal them.
     */
    func reveal(_ items: [HideFolder], showHidden: Bool = false) {
        
        if showHidden {
            self.showHidden(items, andPerform: .reveal)
        } else {
            // reveal only visible ones
            performUrlsAction(.reveal, on: filterHiddenFolders(items, hidden: false), errorDelegate: self)
        }

    }

    /**
     Reveal the selected items using user default preference to make visible any hidden one.
     */
    func revealSelectedObjects() {
        reveal(selectedObjects(), showHidden: Preferences.makeItemsVisibleAtDoubleClick) //UserDefaults.standard.bool(forKey: Preferences.Key.makeItemsVisibleAtDoubleClick))
    }
    
    // MARK: - Actions
    
    // store here the controller for the info window
    var infoWindowController: InfoWindowController?
    
    // store here the controller for the view options window
    var viewOptionsWindowController: ViewOptionsWindowController?
    
    @IBAction internal func openSelection(_ sender: Any) {
        openSelectedObjects()
    }
    
    @IBAction internal func revealSelection(_ sender: Any) {
        revealSelectedObjects()
    }
    
    @IBAction internal func addItemsWithOpenPanel(_ sender: Any) {
        // check if the option key is being pressed
        var optionPressed = false
        if let event = NSApp.currentEvent {
            optionPressed = event.modifierFlags.contains(.option)
        }
        // show hidden files if option pressed
        addItemsWithOpenPanel(showHidden: optionPressed)
    }

    @IBAction internal func toggleInfoWIndow(_ sender: Any) {
        if let controller = infoWindowController {
            // we got a controller for info window, close it
            controller.close()
        } else {
            // create a controller for info window and open it
            setupInfoWindowController()
            infoWindowController?.showWindow(self)
        }
    }
    
    @IBAction internal func toggleViewOptions(_ sender: Any) {
        if let controller = view.window?.windowController as? WindowController {
            // retrieve the window controller and invoke the view options segue
            controller.performSegue(withIdentifier: WindowController.SegueIdentifier.viewOptionsPopoverSegue, sender: controller)
        }
//        if let controller = viewOptionsWindowController {
//            controller.close()
//        } else {
//            setupViewOptionsWindowController()
//            viewOptionsWindowController?.showWindow(self)
//        }
    }
    
    /**
     Instantiate the info window controller from the storyboard and set up its represented object as the Hide Folders controller and delegate as self.
     */
    internal func setupInfoWindowController() {
        // instantiate the info window controller from the storyboard
        let storyboard = NSStoryboard(name: StoryboardId.mainStoryboard, bundle: nil)
        if let controller = storyboard.instantiateController(withIdentifier: StoryboardId.infoWindowController) as? InfoWindowController {
            controller.contentViewController?.representedObject = hideFoldersController
            controller.window?.delegate = self
            infoWindowController = controller
        }
    }
    
    /**
     Instantiate the View Options window controller from the storyboard and set up its represented object and delegate as self.
     */
    internal func setupViewOptionsWindowController() {
       let storyboard = NSStoryboard(name: StoryboardId.mainStoryboard, bundle: nil)
        if let controller = storyboard.instantiateController(withIdentifier: StoryboardId.viewOptionsWindowController) as? ViewOptionsWindowController {
            controller.contentViewController?.representedObject = self
            controller.window?.delegate = self
            viewOptionsWindowController = controller
        }
    }
    
    /**
     Get the tab index from menu tag.
     */
    @IBAction internal func viewModeMenuAction(_ sender: NSMenuItem) {
        // get index based on menu tag
        selectedTabViewItemIndex = sender.tag
    }
    
    /**
     Get the tab index from selected segment.
     */
    @IBAction internal func viewModeAction(_ sender: NSSegmentedControl) {
        selectedTabViewItemIndex = sender.selectedSegment
    }

    /**
     Hide the selected items.
     */
    @IBAction internal func hideSelection(_ sender: Any) {
        setHidden(true, hideFolders: selectedObjects(hidden: false))
    }
    
    /**
     Show the selected items.
     */
    @IBAction internal func showSelection(_ sender: Any) {
        setHidden(false, hideFolders: selectedObjects(hidden: true))
    }


}

extension ViewController: NSMenuItemValidation {
    
    // MARK: - Menus
    
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        guard let action = menuItem.action else { return true }
        
        switch action {
        case #selector(hideSelection),
             #selector(showSelection):
            
            // if action is show we need hidden objects
            // if action is hide we need visible objects
            let wantsHidden = (action == #selector(showSelection)) ? true : false
            
            let selected = selectedObjects(hidden: wantsHidden)
            return MenuManager.validateMenuItem(menuItem, forCountedAction: action, count: selected.count)

        case #selector(openSelection),
             #selector(revealSelection):
            
            // User preference to show hidden items when processing them
            let showHidden = Preferences.makeItemsVisibleAtDoubleClick //UserDefaults.standard.bool(forKey: Preferences.Key.makeItemsVisibleAtDoubleClick)
            
            let selected = showHidden ? selectedObjects() : selectedObjects(hidden: false)
            return MenuManager.validateMenuItem(menuItem, forCountedAction: action, count: selected.count)
            
        case #selector(toggleInfoWIndow):
            return MenuManager.validateMenuItem(menuItem, forFlaggedAction: action, flag: (infoWindowController == nil))

        default:
            return true
            
        }
        
    }

}

extension ViewController: NSToolbarItemValidation {
        
    // MARK: - Toolbar

        func validateToolbarItem(_ item: NSToolbarItem) -> Bool {
            switch item.itemIdentifier {
            case WindowController.ToolbarIdentifier.hideButton:
                // activate when there is some visible object among selection
                return !selectedObjects(hidden: false).isEmpty
            case WindowController.ToolbarIdentifier.showButton:
                // activate when there is some hidden object among selection
                return !selectedObjects(hidden: true).isEmpty
                // password checkbox moved away from toolbar.
    //        case WindowController.ToolbarIdentifier.passwordCheckButton:
    //            guard let item = item as? ControlToolbarItem,
    //                let checkBox = item.view as? NSButton else { return false }
    //            checkBox.state = appDelegate.passwordRequired ? NSOnState : NSOffState
    //            return true
            case WindowController.ToolbarIdentifier.viewSegmentedControl:
                // select the appropriate segment
                guard let item = item as? ControlToolbarItem,
                    let segmentedControl = item.view as? NSSegmentedControl else { return false }
                segmentedControl.selectedSegment = selectedTabViewItemIndex
                return true
            default:
                return true
            }
        }
}

extension ViewController: NSWindowDelegate {
    // observe the close event of our observed windows and nil reference to their controllers
    func windowWillClose(_ notification: Notification) {
        if let _ = (notification.object as? NSWindow)?.windowController as? ViewOptionsWindowController {
            viewOptionsWindowController = nil
        } else if let _ = (notification.object as? NSWindow)?.windowController as? InfoWindowController {
            infoWindowController = nil
        }
    }
}

extension ViewController: HideFoldersControllerDelegate {
    // Hook to the first fetch, use it as an init flag to set up interface
    func hideFoldersController(_ controller: HideFoldersController, didFetch objects: Any) {
        guard !fetched else { return }
        
        // one shot only
        fetched = true
        
        guard Preferences.makeItemsVisibleAtLaunch,  //UserDefaults.standard.bool(forKey: Preferences.Key.makeItemsVisibleAtLaunch),
            let objects = (objects as? [HideFolder])?.compactMap({ hideFolder -> HideFolder? in
                return hideFolder.hidden ? hideFolder : nil
            })
            else { return}
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.setHidden(false, hideFolders: objects)
        }
    }
}

/**
 Abstract superclass for our content views.
 */
class ContentViewController: NSViewController, DeleteDelegate {

    /**
     Constants for popover segues.
     */
    struct SegueIdentifier {
        static let viewOptionsListPopoverSegue = NSStoryboardSegue.Identifier("ViewOptionsListPopoverSegue")
        static let viewOptionsCollectionPopoverSegue = NSStoryboardSegue.Identifier("ViewOptionsCollectionPopoverSegue")
    }
    
    // the password check button
    @IBOutlet weak var lockButton: NSButton!
    // the background message text field
    @IBOutlet weak var messageText: MessageText!
    
    /**
     We're representing our root view controller.
     */
    override var representedObject: Any? {
        didSet {
            guard let _ = representedObject as? ViewController else {
                fatalError("Not a valid View Controller")
            }
        }
    }
    
    // MARK: - utility vars

    /**
     Flag to disable controller selection observation.
     */
    fileprivate var ignoreSelection = false
    /**
     Flag to disable controller objects change observation.
     */
    fileprivate var ignoreControllerChange = false

    /**
     The root view controller.
     */
    var viewController: ViewController {
        return representedObject as! ViewController
    }
    
    /**
     The controller holding our data.
     */
    @objc var hideFoldersController: HideFoldersController {
        return viewController.hideFoldersController
    }
    
    /**
     The core data managed object context.
     */
    var managedObjectContext: NSManagedObjectContext? {
        return viewController.managedObjectContext
    }
    
    /**
     Our Hide Folder objects properly arranged.
     */
    var objects: [HideFolder] {  //= [Draggable]()
        return viewController.objects
    }
    
    /**
     Got any object?
     */
    var hasObjects: Bool {
        return viewController.hasObjects
    }
    
    /**
     Should we hide the welcome message?
     */
    @objc dynamic var hideMessage: Bool {
        return viewController.hideMessage  //!objects.isEmpty
    }
    
    /**
     The info shown in the bottom status bar, reports how many objects we got and how many of them are currently selectd.
     */
    @objc dynamic var info: String {
        let itemsCount = objects.count
        if itemsCount == 0 {
            return ""
        } else {
            let selectionCount = hideFoldersController.selectionIndexes.count
            if selectionCount > 0 {
                let selectedString = Pluralizable.selected.countedLocalizedString(count: selectionCount, lowercased: true)
                let ofString = Localizable.of.localizedString(lowercased: true)
                return "\(selectionCount) \(ofString) \(itemsCount) \(selectedString)"
            } else {
                let itemString = Pluralizable.item.countedLocalizedString(count: itemsCount, lowercased: true)
                return "\(itemsCount) \(itemString)"
            }
        }
    }
    
    /**
     Utility var for the make visible at double click option.
     */
    fileprivate var showHidden: Bool {
        return Preferences.makeItemsVisibleAtDoubleClick //UserDefaults.standard.bool(forKey: Preferences.Key.makeItemsVisibleAtDoubleClick)
    }

    // MARK: - utility functions
    
    /**
     Update the password check box state.
     */
    private func updateLockButton(with value: Bool) {
        lockButton.state = value ? .on : .off
    }
    
    /**
     Fill the background message with an RTF file in the bundle.
     */
    private func setupBackgroundMessage() {
        if let backgroundMessageUrl = Bundle.main.url(forResource: "BackgroundMessage", withExtension: "rtf"),
            let backgroundMessage = try? NSMutableAttributedString(url: backgroundMessageUrl, options: [:], documentAttributes: nil) {
            messageText.attributedStringValue = backgroundMessage
        }
    }
    
    // MARK: - lifecycle
    
    override func viewDidLoad() {
        
        // set up the observing
        setupObserving()
        
        // set up lock button state
        updateLockButton(with: viewController.appDelegate.passwordRequired)
        
        // set up the background message
        setupBackgroundMessage()
        
    }
    
    deinit {
        // clean up the observing
        cleanupObserving()
    }
    
    // MARK: - observing
    
    // context for observing our model array controller
    private var hideFoldersControllerChangeContext = 0
    private var hideFoldersControllerSelectionContext = 0
    private var fetchedContext = 0
    
    // context for observing password setting
    private var passwordRequiredChangeContext = 0
    
    // proxy observer for popover events
    private var viewOptionsPopoverObserver: AnyObject?
    // keep track of open state of view options popover
    fileprivate var viewOptionsPopoverOpened = false

    private func setupObserving() {
        
        // observe the controller, for not yet clear reason must set up controller observation here or app will crash.
        setupControllerObserving()
        
        // observe fetch
        viewController.addObserver(self,
                                   forKeyPath: ViewController.Key.fetched,
                                   options: .new,
                                   context: &fetchedContext)
        
        // observe password from app delegate
        viewController.addObserver(self,
                                   forKeyPath: "appDelegate.passwordRequired",
                                   options: .new,
                                   context: &passwordRequiredChangeContext)
        
        // observe the options popover notifications
        viewOptionsPopoverObserver = NotificationCenter.default.addObserver(forName: NSPopover.didCloseNotification, object: nil, queue: nil) { notification in
            if let _ = (notification.object as? NSPopover)?.contentViewController as? ViewOptionsController {
                self.viewOptionsPopoverOpened = false
            }
        }
        
    }
    
    private func setupControllerObserving() {
        // observe ourselves our model array controller, since we don't want to bind it to the collection view
        // maybe we can skip this when we'll bind it to our table view
        hideFoldersController.addObserver(self,
                                          forKeyPath: HideFoldersController.ObservationKey.arrangedObjects,
                                          options: .new,
                                          context: &hideFoldersControllerChangeContext)
        hideFoldersController.addObserver(self,
                                          forKeyPath: HideFoldersController.ObservationKey.selectionIndexes,
                                          options: .new,
                                          context: &hideFoldersControllerSelectionContext)
        
    }
    
    private func cleanupObserving() {
        // clean up the controller observing
        hideFoldersController.removeObserver(self,
                                             forKeyPath: HideFoldersController.ObservationKey.arrangedObjects)
        hideFoldersController.removeObserver(self,
                                             forKeyPath: HideFoldersController.ObservationKey.selectionIndexes)
        
        // clean up the password observing from app delegate
        viewController.removeObserver(self,
                                      forKeyPath: "appDelegate.passwordRequired")
        
        // clean up observing the options popover notifications
        guard let observer = viewOptionsPopoverObserver else { return }
        NotificationCenter.default.removeObserver(observer)
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        
        if let context = context {
//            let possibleContexts = [UnsafeMutableRawPointer(&hideFoldersControllerChangeContext),
//                                    UnsafeMutableRawPointer(&hideFoldersControllerSelectionContext),
//                                    UnsafeMutableRawPointer(&fetchedContext),
//                                    UnsafeMutableRawPointer(&passwordRequiredChangeContext)
//            ]
            
            switch context {
                // controller observing
            case &hideFoldersControllerChangeContext: //possibleContexts[0]: // UnsafeMutableRawPointer(&hideFoldersControllerChangeContext):
                // trigger hideMessage KVO
                willChangeValue(forKey: #keyPath(hideMessage))
                // trigger an event for objects change
                objectsDidChange()
                didChangeValue(forKey: #keyPath(hideMessage))
                
            case &hideFoldersControllerSelectionContext: //possibleContexts[1]: //UnsafeMutableRawPointer(&hideFoldersControllerSelectionContext):
                // trigger info KVO
                willChangeValue(forKey: #keyPath(info))
                // trigger an event for selection change
                selectionDidChange()
                didChangeValue(forKey: #keyPath(info))
                
                // view controller observing
            case &fetchedContext: //possibleContexts[2]: //UnsafeMutableRawPointer(&fetchedContext):
                // trigger hideMessage KVO
                willChangeValue(forKey: #keyPath(hideMessage))
                // controller ready to be observed, for not yet clear reason can't set up controller observation here.
//                setupControllerObserving()
                // trigger an event for objects change
                objectsDidChange()
                didChangeValue(forKey: #keyPath(hideMessage))
                // one shot only, let's remove observation here
                viewController.removeObserver(self, forKeyPath: ViewController.Key.fetched)
                
                // app delegate password observing
            case &passwordRequiredChangeContext: //possibleContexts[3]: //UnsafeMutableRawPointer(&passwordRequiredChangeContext):
                if let value = change?[.newKey] as? Bool {
                    updateLockButton(with: value)
                }
                
            default:
                // pass through
                break
            }

//            possibleContexts.forEach { $0.deallocate() }
        }
        
        
    }
    
    // MARK: - segues
    
    override func prepare(for segue: NSStoryboardSegue, sender: Any?) {
        guard let identifier = segue.identifier else { return }
        
        switch identifier {
        case SegueIdentifier.viewOptionsCollectionPopoverSegue,
             SegueIdentifier.viewOptionsListPopoverSegue:
            // make sure the destination is a Tab view controller
            guard let optionsTabViewController = segue.destinationController as? NSTabViewController else { return }
            // update our popover open flag
            viewOptionsPopoverOpened = true
            // select the appropriate pane
            optionsTabViewController.selectedTabViewItemIndex = viewController.selectedTabViewItemIndex
            // inject our root view controller as represented object
            optionsTabViewController.representedObject = viewController
            
        default:
            print("unknown segue \(identifier)")
        }
    }

    override func shouldPerformSegue(withIdentifier identifier: NSStoryboardSegue.Identifier, sender: Any?) -> Bool {
        switch identifier {
        case SegueIdentifier.viewOptionsCollectionPopoverSegue,
             SegueIdentifier.viewOptionsListPopoverSegue:
            // prevent opening the same popover more than once at a time
            return !viewOptionsPopoverOpened
        default:
            print("unknown segue \(identifier)")
            return false
        }
    }

    // MARK: - events
    
    func objectsDidChange() {
        // leave as an event for subclasses
    }
    
    func selectionDidChange() {
        // leave as an event for subclasses
    }
    
    // MARK: - Remove
    
    /**
     Remove the objects currently selected items from the store
     - parameter completionHandler
     An optional block to be performed after removing the items, passing the actually deleted objects.
     */
    func removeSelection(completionHandler: (([HideFolder]?) -> ())? = nil) {
        // check if user is pressing the shift-option-command key combination to set the remove hidden flag
        let removeHidden = NSApp.currentEvent?.modifierFlags.contains([.shift, .control, .option]) ?? false
        // let the root view controller do the job
        return viewController.removeSelectedObjects(removeHidden: removeHidden, completionHandler: completionHandler)
    }
    
    /**
     Convenience function, remove the passed object.
     - parameter hideFolder
     The object to remove.
     */
    func remove(_ hideFolder: HideFolder) {
        // check if user is pressing the shift-option-command key combination to set the remove hidden flag
        let removeHidden = NSApp.currentEvent?.modifierFlags.contains([.shift, .control, .option]) ?? false
        // let the root view controller do the job
        viewController.remove(objects: [hideFolder], removeHidden: removeHidden)
    }
    
    // MARK: Delete delegate
    
    /**
     Remove the currently selected objects from the store.
     */
    @discardableResult func handleDelete() -> Bool {
        removeSelection()
        return true
    }

    // MARK: - hide
    
    /**
     Hide the passed object.
     */
    func hide(_ hideFolder: HideFolder) {
        viewController.setHidden(true, hideFolders: [hideFolder])
    }

    // MARK: - show
 
    /**
     Show the passed object.
     */
    func show(_ hideFolder: HideFolder) {
        viewController.setHidden(false, hideFolders: [hideFolder])
    }

    // MARK: - open
    
    /**
     Open the passed object.
     */
    func open(_ hideFolder: HideFolder) {
        viewController.open([hideFolder],
                            showHidden: showHidden)
    }
    
    // MARK: - Reveal
    
    /**
     Reveal the passed objects.
     */
    func reveal(_ hideFolder: HideFolder) {
        viewController.reveal([hideFolder],
                              showHidden: showHidden)
    }

    // MARK: - Actions
    
    /**
     Hide the currently selected objects.
     */
    @IBAction internal func hideSelection(_ sender: Any) {
        viewController.hideSelection(sender)
    }
    
    /**
     Show the currently selected objects.
     */
    @IBAction internal func showSelection(_ sender: Any) {
        viewController.showSelection(sender)
    }
   
    /**
     Remove the currently selected objects.
     */
    @IBAction internal func deleteSelection(_ sender: Any) {
        handleDelete()
    }

}

extension ContentViewController: NSMenuItemValidation, NSToolbarItemValidation {
    
    // MARK: - Menu
    
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        guard let action = menuItem.action else { return true }
        
        switch action {
        case #selector(deleteSelection):
            // call menu manager implementation
            return MenuManager.validateMenuItem(menuItem,
                                               forCountedAction: action,
                                               count: viewController.selectedObjects().count)

        default:
            // just call view controller implementation, if it responds to the action
            if viewController.responds(to: action) {
                return viewController.validateMenuItem(menuItem)
            }
        }
        
        return true
        
    }

    // MARK: - Toolbar
    
    func validateToolbarItem(_ item: NSToolbarItem) -> Bool {
        switch item.itemIdentifier {
        case WindowController.ToolbarIdentifier.hideButton,
             WindowController.ToolbarIdentifier.showButton:
            // just call the view controller implementation
            return viewController.validateToolbarItem(item)
        default:
            return true
        }
    }

}

// MARK: - Alert delegate

extension ViewController: NSAlertDelegate {
    /**
     Implement alert delegate to show the help link.
     */
    func alertShowHelp(_ alert: NSAlert) -> Bool {
        Link.openUrl(forTag: .help)
        return true
    }
}

extension HideFoldersController {
    /**
     Useful keys for observing the controller.
     */
    struct ObservationKey {
        static let arrangedObjects = "arrangedObjects"
        static let selectionIndexes = "selectionIndexes"
    }
}

extension CollectionView {
    /**
     Useful keys for observing the Collection view.
     */
    struct ObservationKey {
        static let layoutStyle = "layoutStyle"
    }
}

/**
 The controller for the Collection view.
 */
class CollectionViewController: ContentViewController, CollectionViewManagerDataSource {

    /**
     Hook to our Collection view.
     */
    @IBOutlet weak var collectionView: CollectionView!
    
    /**
     A manager to lift most of the Collection handling burden from the view controller.
     */
    @objc lazy var collectionViewManager: CollectionViewManager = {
        return CollectionViewManager(collectionView: self.collectionView, dataSource: self)
    }()
    
    /**
     State flag to defer scrolling after the selection observer has been triggered.
     */
    fileprivate var shouldScrollToSelection = false

    // MARK: - lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // set up the collection view, of which we're the data source
        collectionView.setDraggingSourceOperationMask(.every, forLocal: true)
        collectionView.register(NSNib(nibNamed: ObjectItemView.Key.name,
                                      bundle: nil),
                                forItemWithIdentifier: ObjectItem.Key.identifier)
        
        collectionView.registerForDraggedTypes([IndexHolder.dataType, .fileUrlType])
        
        // install the message text view in the Collection view background
        messageText.removeFromSuperview()
        collectionViewManager.backgroundMessage = messageText
        
        // init default size, will be taken from prefs
        collectionViewManager.loadPrefs()

    }
    
    override func viewWillAppear() {
        // time to properly sort the objects array
        updateSort(with: collectionViewManager.layoutStyle)
        // make sure to update scrollers triggering a size change
        collectionView.setFrameSize(collectionView.bounds.size)
        // call super, just in case
        super.viewWillAppear()
    }
    
    override func viewWillDisappear() {
        // time to save settings
        collectionViewManager.savePrefs()
        // call super, just in case
        super.viewWillDisappear()
   }
    
    // MARK: - events
    
    /**
     The controller objects did change.
     */
    override func objectsDidChange() {
        // let super do its thing
        super.objectsDidChange()
        if !ignoreControllerChange {
            // reload the collection view
            collectionView.reloadData()
        }
    }
    
    // MARK: - selection
    
    /**
     The controller selection did change.
     */
    override func selectionDidChange() {
        // let super do its thing
        super.selectionDidChange()
        if !ignoreSelection {
            // create a set of index paths for the new selection
            let controllerSelected = Set(hideFoldersController.selectionIndexes.map { IndexPath(item: $0, section: 0) })
            // update the selection in the Collection view, scrolling to selection if required
            collectionViewManager.selectItems(at: controllerSelected, scrollToSelected: shouldScrollToSelection)
            // reset shouldScrollToSelection
            shouldScrollToSelection = false
        }
    }
    
    /**
     Update selection of passed controller with passed data.
     - parameter controller
     The controller whose selection we'll update.
     - parameter selected
     Bool representing the selected state.
     - parameter indexSet
     The set of indexes for which we're going to update the selection state.
     */
    func updateSelectionInController(_ controller: HideFoldersController, selected: Bool, forItemsAt indexSet: IndexSet) {
        // set the ignore selection flag to avoid circular recursion
        ignoreSelection = true
        if selected {
            // select objects at the passed indexes
            controller.addSelectionIndexes(indexSet)
        } else {
            // deselect objects at the passed indexes
            controller.removeSelectionIndexes(indexSet)
        }
        // reset the ignore selection flag
        ignoreSelection = false
    }

    // MARK: - sort
    
    /**
     Set appropriate sort descriptors based on the passed style.
     - parameter newStyle
     The layout style that embeds the sort requirements.
     */
    func updateSort(with newStyle: CollectionView.LayoutStyle) {
        // get current sort descriptors
        var sortDescriptors = hideFoldersController.sortDescriptors

        switch newStyle {
        case let .ordered(key) where key != nil:
            // try to get the index of the sort descriptor whose key matches the wanted one.
            if let index = sortDescriptors.firstIndex(where: {
                $0.key == key
            }) {
                // got it, just move it at the top of the array
                sortDescriptors.moveAtTop(elementAt: index)
            } else {
                // wanted sort descriptor doesn't exist yet, create it
                let sortDescriptor = NSSortDescriptor(key: key, ascending: true)
                // install it at the top of the array
                sortDescriptors.insert(sortDescriptor, at: 0)
            }
        default:  // free or grid
            // just remove sorting
            sortDescriptors = []
            hideFoldersController.sortDescriptors = sortDescriptors
            // and we're done
            return
        }
        
        // if no object to sort, we're done
        guard !objects.isEmpty else { return }
        
        // get an array of objects properly sorted
        let newOrder = (objects as NSArray).sortedArray(using: sortDescriptors) as! [HideFolder]

        collectionView.animator().performBatchUpdates({
            // animate the sort, don't know why doesn't work automatically :-(
            for (index, object) in newOrder.enumerated() {
                if let oldIndex = objects.firstIndex(of: object),
                    oldIndex != index {
                    collectionView.moveItem(at: IndexPath(item: oldIndex, section: 0),
                                            to: IndexPath(item: index, section: 0))
               }
            }
        }, completionHandler: { _ in
            // time to set the descriptors in the controller
            self.hideFoldersController.sortDescriptors = sortDescriptors
        })
        
    }
    
    // MARK: Drag
    
    /**
     Keep track of drag starting point.
     */
    fileprivate var dragStart = NSZeroPoint
    /**
     Keep track of drag starting scroll point.
     */
    fileprivate var scrollStart = NSZeroPoint

    // MARK: - Actions
    
    /**
     Helper function to show/hide selected items.
     - parameter value
     True if we want to hide the selected items, false if we want to show them
     */
    internal func setHidden(_ value: Bool) {
        ignoreControllerChange = true
        ignoreSelection = true
        viewController.setHidden(value, hideFolders: viewController.selectedObjects(hidden: !value), completionHandler:  { _ in
            DispatchQueue.main.async {
                self.ignoreControllerChange = false
                self.ignoreSelection = false
            }
        })
    }
    
    /**
     Hide the selected items.
     */
    @IBAction internal override func hideSelection(_ sender: Any) {
        setHidden(true)
    }
    
    /**
     Show the selected items.
     */
    @IBAction internal override func showSelection(_ sender: Any) {
        setHidden(false)
    }

    @IBAction internal override func deleteSelection(_ sender: Any) {
        handleDelete()
    }
    
    /**
     Align objects to a grid.
     */
    @IBAction internal func cleanUp(_ sender: Any) {
        // get the selection
        var items = viewController.selectedObjects()
        if items.isEmpty {
            // if no selection align all objects
            items = objects
        }
        // align items, starting at top left
        collectionViewManager.alignObjects(items, preferredOrigin: NSZeroPoint)
    }
    
    /**
     Misnamed, it actually always attempts to present the view options popover.
     */
    @IBAction internal func toggleViewOptions(_ sender: Any) {
        self.performSegue(withIdentifier: SegueIdentifier.viewOptionsCollectionPopoverSegue, sender: self)
    }

//    // MARK: - Toolbar
//    
//    override func validateToolbarItem(_ item: NSToolbarItem) -> Bool {
//        switch item.itemIdentifier {
//        case WindowController.ToolbarIdentifier.hideButton,
//             WindowController.ToolbarIdentifier.showButton:
//            // just call the view controller implementation
//            return viewController.validateToolbarItem(item)
//        default:
//            return true
//        }
//    }
    
    // MARK: - Menus
    
    override func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        guard let action = menuItem.action else { return true }
        
        switch action {
        case #selector(cleanUp):
            let count = hideFoldersController.selectionIndexes.count
            // call Menu manager implementation
            return MenuManager.validateMenuItem(menuItem,
                                                forCountedAction: action,
                                                count: count,
                                                forceAllow: (collectionViewManager.layoutStyle != .ordered(nil)) && hasObjects)

        default:
            // call super implementation
            return super.validateMenuItem(menuItem)
        }
        
    }
    
}

// MARK: Collection view delegate

extension CollectionViewController: CollectionViewDelegate {

    func collectionView(_ collectionView: CollectionView, willChangeStyle newStyle: CollectionView.LayoutStyle) {
        // style changed, time to update sort
        updateSort(with: newStyle)
    }

    func collectionView(_ collectionView: CollectionView, doubleClickedItemAt indexPath: IndexPath, with event: NSEvent) {
        if event.modifierFlags.contains(.option) {
            // reveal all selected items
            viewController.revealSelectedObjects()
        } else {
            // open all selected items
            viewController.openSelectedObjects()
        }
    }
    
}

// MARK: Collection view data source

extension CollectionViewController: NSCollectionViewDataSource {

    func collectionView(_ collectionView: NSCollectionView, numberOfItemsInSection section: Int) -> Int {
        guard viewController.fetched else { return 0 }
        return objects.count
    }
    
    func collectionView(_ collectionView: NSCollectionView, itemForRepresentedObjectAt indexPath: IndexPath) -> NSCollectionViewItem {

        let item = collectionView.makeItem(withIdentifier: ObjectItem.Key.identifier, for: indexPath)
        
        if let objectItem = item as? ObjectItem,
            let layout = collectionView.collectionViewLayout as? ItemsHolder {
            // utilize the layout to set up the item
            objectItem.updateIconSize(layout.iconSize)
            objectItem.updateTextSize(layout.textSize)
        }

        item.representedObject = objects[indexPath.item]
        
        return item
        
    }

}

// MARK: Collection view delegate

extension CollectionViewController: NSCollectionViewDelegate {
   
    func collectionView(_ collectionView: NSCollectionView, didSelectItemsAt indexPaths: Set<IndexPath>) {
        // time to sync the controller selection
        updateSelectionInController(hideFoldersController, selected: true, forItemsAt: IndexSet(indexPaths.map { $0.item }))
    }
    
    func collectionView(_ collectionView: NSCollectionView, didDeselectItemsAt indexPaths: Set<IndexPath>) {
        // time to sync the controller selection
        updateSelectionInController(hideFoldersController, selected: false, forItemsAt: IndexSet(indexPaths.map { $0.item }))
    }
    
    func collectionView(_ collectionView: NSCollectionView, canDragItemsAt indexPaths: Set<IndexPath>, with event: NSEvent) -> Bool {
        
        if let collectionView = collectionView as? CollectionView,
            collectionView.layoutStyle == .ordered(nil) {
            // ordered layout can't be moved
            return false
        }
        
        // set up start drag position and scroll
        dragStart = event.locationInWindow
        if let scrollView = collectionView.enclosingScrollView {
            scrollStart = scrollView.documentVisibleRect.origin
        }
        
        return true
        
    }
    
    func collectionView(_ collectionView: NSCollectionView, pasteboardWriterForItemAt indexPath: IndexPath) -> NSPasteboardWriting? {
        // return the helper object conforming to the Pasteboard writing protocol and holding the indexes of dragged objects
        return IndexHolder(with: indexPath.item)
    }
    
    func collectionView(_ collectionView: NSCollectionView, draggingSession session: NSDraggingSession, endedAt screenPoint: NSPoint, dragOperation operation: NSDragOperation) {
        // drag ended, reset the start drag position
        dragStart = NSZeroPoint
        scrollStart = NSZeroPoint
    }
    
    func collectionView(_ collectionView: NSCollectionView, validateDrop draggingInfo: NSDraggingInfo, proposedIndexPath proposedDropIndexPath: AutoreleasingUnsafeMutablePointer<NSIndexPath>, dropOperation proposedDropOperation: UnsafeMutablePointer<NSCollectionView.DropOperation>) -> NSDragOperation {
        
        // some debug checks to cope with Sierra vs. El Capitan drop handling differences
//        let indexPath = proposedDropIndexPath.pointee
//        let operation = proposedDropOperation.pointee
//        print("validating drop at \(indexPath.item) in section \(indexPath.section) with operation \(operation == .before ? "before" : "on")")
        
        // force drop on and 0 index to allow drop on the entire surface
        proposedDropOperation.pointee = .on
        proposedDropIndexPath.pointee = IndexPath(item: 0, section: 0) as NSIndexPath

        // read the pasteboard
        let pasteboard = draggingInfo.draggingPasteboard
        if pasteboard.canReadItem(withDataConformingToTypes: [IndexHolder.dataType.rawValue]) {
            // internal drag
            return [.move]
        }
        
        if let _ = pasteboard.availableType(from: [.fileUrlType]) {
            // drag from elsewhere
            return [.copy]
        }
//        if #available(OSX 10.13, *) {
//            if let _ = pasteboard.availableType(from: [.fileURL]) {
//                // drag from elsewhere
//                return [.copy]
//            }
//        } else {
//            // Fallback on earlier versions
//            if let _ = pasteboard.availableType(from: [.filePromise]) {
//                // drag from elsewhere
//                return [.copy]
//            }
//        }
        
        // no drop allowed
        return []
    }
    
    func collectionView(_ collectionView: NSCollectionView, acceptDrop draggingInfo: NSDraggingInfo, indexPath: IndexPath, dropOperation: NSCollectionView.DropOperation) -> Bool {
        
        // align to grid option is set in the grid layout style
        var alignToGrid = ((collectionView as! CollectionView).layoutStyle == .grid)

        //  if the command key was pressed we want to invert align to grid setting
        if let invertAlign = NSApp.currentEvent?.modifierFlags.contains(.command),
            invertAlign {
            alignToGrid = !alignToGrid
        }

        /**
         Internal helper to compute the drop point in collection view coordinates.
         - parameter dropPoint
         The point in window coordinates.
         */
        func pointInView(dropPoint: NSPoint) -> NSPoint {
            var point = collectionView.convert(dropPoint, from: nil)
            if !alignToGrid,
                let itemSize = (collectionView.collectionViewLayout as? ItemsHolder)?.itemSize {
                // when not aligning to the grid try to give user best feedback using the drop point as center of positioning item
                point = NSMakePoint(point.x - (itemSize.width / 2), point.y - (itemSize.height / 2))
            }
            return point
        }
        
        // the result var
        var result = false
        // the array to hold dragged internal objects
        var draggedObjects = [HideFolder]() //[DraggableClass]()
        // the array to hold external dragged Urls
        var urls = [URL]()
        
        // the point in window where the drop occurred
        let dropPoint = draggingInfo.draggingLocation
        
        // scan the dragging pasteboard for allowed classes
        draggingInfo.enumerateDraggingItems(options: .concurrent,
                                            for: collectionView,
                                            classes: [IndexHolder.self, NSURL.self],
                                            searchOptions: [:]) { (item, _, _) in
                                                if let indexHolder = item.item as? IndexHolder {
//                                                    print("item at index \(indexHolder.index)")
                                                    // an internal drag, append it to the list of dragged objects
                                                    draggedObjects.append(self.objects[indexHolder.index])
                                                } else if let url = item.item as? URL {
//                                                    print("url: \(url.lastPathComponent)")
                                                    // a drag from the Finder, append it to the list of dragged URLs
                                                    urls.append(url)
                                                }
        }
        
        if !draggedObjects.isEmpty {
            // internal dragged objects
            
            // accept the drop
            result = true
            
            // compute the offset point
            let offset: NSPoint = {
                var point = NSMakePoint(dropPoint.x - dragStart.x, dropPoint.y - dragStart.y)
                if let scrollView = collectionView.enclosingScrollView {
                    let scrollPoint = scrollView.documentVisibleRect.origin
                    let scrollOffset = NSMakePoint(scrollPoint.x - scrollStart.x, scrollPoint.y - scrollStart.y)
                    point = NSMakePoint(point.x + scrollOffset.x, point.y - scrollOffset.y)
                }
                return point
            }()
            
            // move objects by offset
            collectionViewManager.offsetObjects(draggedObjects, offset: offset) //, alignToGrid: alignToGrid)
            collectionViewManager.bringObjectsToFront(draggedObjects)

            if alignToGrid {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
                    // align items nearest as possible to the drop point
                    self.collectionViewManager.alignObjects(draggedObjects, preferredOrigin: pointInView(dropPoint: dropPoint))
                }
            }
            
        }
        
        if !urls.isEmpty {
            // external dragged objects

            // accept the drop
            result = true
            
            // add urls at dropped point
            if collectionViewManager.layoutStyle == .ordered(nil) {
                // animation required, take charge of completion handler
                
                // set flag to avoid triggering controller change observation
                ignoreControllerChange = true
                
                viewController.addUrls(urls,
                                       at: pointInView(dropPoint: dropPoint),
                                       alignToGrid: false,
                                       with: { hideFolders in
                                        if !hideFolders.isEmpty {
                                            // got some HideFolder objects in the array
                                            
                                            DispatchQueue.main.async {
                                                //  rearrange our objects
                                                self.hideFoldersController.rearrangeObjects()
                                                // get the indexes of just added objects
                                                let addedIndexes = self.viewController.indexPathsFromObjects(hideFolders)
                                                // animate the insertion
                                                self.collectionViewManager.insertItems(at: addedIndexes)
                                                // reset flag
                                                self.ignoreControllerChange = false
                                                // set flag to signal we want to scroll to selection
                                                self.shouldScrollToSelection = true
                                                // select the just added objects
                                                self.hideFoldersController.setSelectedObjects(hideFolders)
                                            }
                                        }
                })
                
            } else {
                // no animation dance, just add the urls
                viewController.addUrls(urls, at: pointInView(dropPoint: dropPoint), alignToGrid: alignToGrid)
            }
            
        }
        
        return result

    }
    
}

// MARK: Collection view layout delegate

extension CollectionViewController: CollectionViewLayoutDelegate {
    
    func layoutAttributesForCollectionView(_ collectionView: CollectionView, layout: ItemsHolder) -> [NSCollectionViewLayoutAttributes] {
        guard viewController.fetched else { return [] }
        
        return objects.enumerated().map { (index: Int, hideFolder: HideFolder) -> NSCollectionViewLayoutAttributes in
            let layoutAttributes = NSCollectionViewLayoutAttributes(forItemWith: IndexPath(item: index, section: 0))
            // safety net, fix eventual negative values of origin
            layoutAttributes.frame = NSMakeRect(max(0.0, hideFolder.origin.x), max(0.0, hideFolder.origin.y), layout.itemSize.width, layout.itemSize.height)
            layoutAttributes.zIndex = hideFolder.zIndex
            
            return layoutAttributes
        }
        
    }
    
    func collectionViewItemWillChangeSize(_ collectionView: CollectionView, layout: ItemsHolder, newValue: NSSize) {
        // compute the offset ratio to keep items relative distance
        // will be a negative value if the size is shrinking
        let offsetRatioX = (newValue.width / layout.itemSize.width) * (newValue.width > layout.itemSize.width ? 1 : -1)
        let offsetRatioY = (newValue.height / layout.itemSize.height) * (newValue.height > layout.itemSize.height ? 1 : -1)
        
        objects.forEach {
            $0.origin.x += offsetRatioX
            $0.origin.y += offsetRatioY
            
        }
        
    }
    
}

/**
 A class to drag objects represented by indexes.
 */
class IndexHolder: NSObject, NSSecureCoding, NSPasteboardWriting, NSPasteboardReading {
    
    static var supportsSecureCoding: Bool {
        return true
    }
    
    /**
     The data type identifier for our class.
     */
    static let dataType = NSPasteboard.PasteboardType(rawValue: "com.altomac.indexHolderDataType")
    
    /**
     The index we represent.
     */
    var index = 0
    
    init(with index: Int) {
        self.index = index
    }
    
    // MARK Coding
    
    required init?(coder aDecoder: NSCoder) {
        index = aDecoder.decodeInteger(forKey: "index")
    }
    
    func encode(with aCoder: NSCoder) {
        aCoder.encode(index, forKey: "index")
    }
    
    // MARK: Pasteboard writing
    
    func writableTypes(for pasteboard: NSPasteboard) -> [NSPasteboard.PasteboardType] {
        return [IndexHolder.dataType]
    }
    
    func pasteboardPropertyList(forType type: NSPasteboard.PasteboardType) -> Any? {
        let data = try? NSKeyedArchiver.archivedData(withRootObject: self, requiringSecureCoding: true)
//        archivedData(withRootObject: self)
        return data
    }
   
    // MARK: Pasteboard reading
    required convenience init?(pasteboardPropertyList propertyList: Any, ofType type: NSPasteboard.PasteboardType) {
        if let coder = propertyList as? NSCoder,
            type == IndexHolder.dataType {
            self.init(coder: coder)
        }
        return nil
    }

    static func readableTypes(for pasteboard: NSPasteboard) -> [NSPasteboard.PasteboardType] {
        return [IndexHolder.dataType]
    }
    
    static func readingOptions(forType type: NSPasteboard.PasteboardType, pasteboard: NSPasteboard) -> NSPasteboard.ReadingOptions {
        return .asKeyedArchive
    }
}

/**
 The controller for our list view.
 */
class ListViewController: ContentViewController, NSTableViewDataSource {
    
    /**
     Hook to our Table view.
     */
    @IBOutlet weak var tableView: TableView!

    /**
     A manager to lift most of the Table handling burden from the view controller.
     */
    @objc lazy var listViewManager: ListViewManager = {
        return ListViewManager(tableView: self.tableView, dataSource: self)
    }()

    /**
     Hide action handler for clicked but not selected objects.
     */
    @IBAction func hideClicked(_ sender: Any) {
        guard let clickedObject = clickedObject(for: sender) else { return }

        hide(clickedObject)
    }

    /**
     Show action handler for clicked but not selected objects.
     */
    @IBAction func showClicked(_ sender: Any) {
        guard let clickedObject = clickedObject(for: sender) else { return }
        
        show(clickedObject)
    }

    /**
     Open action handler for selected objects.
     */
    @IBAction func openSelection(_ sender: Any) {
        viewController.openSelection(sender)
    }

    /**
     Open action handler for clicked but not selected objects.
     */
    @IBAction func openClicked(_ sender: Any) {
        guard let clickedObject = clickedObject(for: sender) else { return }

        open(clickedObject)
    }
   
    /**
     Reveal action handler for selected objects.
     */
    @IBAction func revealSelection(_ sender: Any) {
        viewController.revealSelection(sender)
    }

    /**
     Reveal action handler for clicked but not selected objects.
     */
    @IBAction func revealClicked(_ sender: Any) {
        guard let clickedObject = clickedObject(for: sender) else { return }
        
        reveal(clickedObject)
    }

    /**
     Delete action handler for clicked but not selected objects.
     */
    @IBAction func deleteClicked(_ sender: Any) {
        guard let clickedObject = clickedObject(for: sender) else { return }
        
        remove(clickedObject)
    }
    
    /**
     Double click action handler.
     */
    @IBAction func doubleClicked(_ sender: NSTableView) {
        if let event = NSApp.currentEvent,
            event.modifierFlags.contains(.option) {
            // reveal all selected items
            viewController.revealSelectedObjects()
        } else {
            // open all selected items
            viewController.openSelectedObjects()
        }
    }
    
    // MARK: - events
    
    /**
     The controller objects did change.
     */
    override func objectsDidChange() {
        // let super do its thing
        super.objectsDidChange()
        if !ignoreControllerChange {
            // reload the collection view
            tableView.reloadData()
        }
    }

    // MARK: - lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        tableView.translatesAutoresizingMaskIntoConstraints = false
        // register for URL drops
        tableView.registerForDraggedTypes([.fileUrlType])
//        if #available(OSX 10.13, *) {
//            tableView.registerForDraggedTypes([.fileURL])
//        } else {
//            // Fallback on earlier versions
//            tableView.registerForDraggedTypes([NSPasteboard.PasteboardType(rawValue: kUTTypeFileURL as String)])
//        }
        
        // load settings
        listViewManager.loadPrefs()

    }
    
    override func viewWillAppear() {
        // time to properly sort the objects array
        hideFoldersController.sortDescriptors = listViewManager.sortDescriptors
    }
    
    override func viewWillDisappear() {
        // time to save settings
        listViewManager.savePrefs()
    }
    
    /**
     Get the object represented by the clicked row of our table view or nil if none.
     */
    private var clickedObject: HideFolder? {
        if let row = clickedRow {
            return objects[row]
        }
        return nil
    }
    
    /**
     Get clicked row.
     */
   private var clickedRow: Int? {
        let row = tableView.clickedRow
        return objects.indexValid(row) ? row : nil
    }
    
    /**
     Will be true if the clicked row is not currently selected.
     */
    private var clickedRowOutsideSelection: Bool {
        if let row = clickedRow,
            !indexInSelection(row) {
            return true
        }
        return false
    }
    
    /**
     Get the table row containing the passed view.
     - parameter view
     The view that should be contained in a row.
     */
    private func row(for view: NSView) -> Int? {
        // do our best to get a clicked row
        let row = tableView.row(for: view)
        return objects.indexValid(row) ? row : clickedRow
    }
    
    /**
     Get the object identified by via the sender of the action.
     - parameter sender
     The object that triggered the action.
     */
    private func clickedObject(for sender: Any) -> HideFolder? {
        if let view = sender as? NSView {
            // we got called from a view, likely a button
            return clickedObject(forView: view)
        } else {
            // We got called from something else, likely a menu
            return clickedObject
        }
    }
    
    /**
     Get the object represented by the table row containing the passed view.
     - parameter view
     The view that should be contained in a row.
     */
    private func clickedObject(forView view: NSView) -> HideFolder? {
        if let row = row(for: view) {
            return objects[row]
        }
        return nil
    }
    
    /**
     Check if the passed index is currently selected.
     - parameter index
     The index to check.
     - returns 
     True if the passed index is currently selected.
     */
    private func indexInSelection(_ index: Int) -> Bool {
        return hideFoldersController.selectionIndexes.contains(index)
    }
    
    // MARK: - actions
    
    /**
     Misnamed, it actually always attempts to present the view options popover.
     */
    @IBAction internal func toggleViewOptions(_ sender: Any) {
        self.performSegue(withIdentifier: SegueIdentifier.viewOptionsListPopoverSegue, sender: self)
    }
    
    // MARK: menu
    
    override func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        guard let action = menuItem.action else { return true }
        
        switch action {
        case #selector(hideSelection),
             #selector(showSelection),
             #selector(openSelection),
             #selector(revealSelection),
             #selector(deleteSelection):
            if clickedRowOutsideSelection {
                // No action on selection, disable or hide these menus
                return MenuManager.validateMenuItem(menuItem,
                                                    forCountedAction: action,
                                                    count: hideFoldersController.selectionIndexes.count,
                                                    forceAllow: false)
            } else {
                // perform standard super validation
                return super.validateMenuItem(menuItem)
            }

        case #selector(hideClicked),
             #selector(showClicked):
             if let row = clickedRow,
                !indexInSelection(row) {
                // if action is show we need hidden objects
                // if action is hide we need visible objects
                let wantsHidden = (action == #selector(showClicked)) ? true : false
                
                let count = (objects[row].hidden == wantsHidden) ? 1 : 0
                return MenuManager.validateMenuItem(menuItem, forCountedAction: action, count: count)
             } else {
                // no separate action on clicked row, disable and hide these menus
                menuItem.isHidden = true
                return false
            }

        case #selector(openClicked),
             #selector(revealClicked):
            if let row = clickedRow,
                !indexInSelection(row) {
                // we need visible objects if make items visible option is not set
                let showAnyway = Preferences.makeItemsVisibleAtDoubleClick //UserDefaults.standard.bool(forKey: Preferences.Key.makeItemsVisibleAtDoubleClick)
                
                let count = showAnyway ? 1 : (objects[row].hidden ? 0 : 1)
                return MenuManager.validateMenuItem(menuItem, forCountedAction: action, count: count)
            } else {
                menuItem.isHidden = true
                return false
            }
 
        case #selector(deleteClicked):
            if let row = clickedRow,
                !indexInSelection(row) {
                return MenuManager.validateMenuItem(menuItem, forCountedAction: action, count: 1)
            } else {
                // no separate action on clicked row, disable and hide these menus
              menuItem.isHidden = true
                return false
            }
            
        default:
            return true
        }

    }
    
    // MARK: - Tableview Data source
    
    func tableView(_ tableView: NSTableView, validateDrop info: NSDraggingInfo, proposedRow row: Int, proposedDropOperation dropOperation: NSTableView.DropOperation) -> NSDragOperation {
        // read the pasteboard
        let pasteboard = info.draggingPasteboard
        if let _ = pasteboard.availableType(from: [.fileUrlType]) {
            tableView.setDropRow(-1, dropOperation: .on)
            // drag from Finder
            return [.copy]
        }

//        if #available(OSX 10.13, *) {
//            if let _ = pasteboard.availableType(from: [.URL]) {
//                tableView.setDropRow(-1, dropOperation: .on)
//                // drag from Finder
//                return [.copy]
//            }
//        } else {
//            // Fallback on earlier versions
//            if let _ = pasteboard.availableType(from: [.filePromise]) {
//                tableView.setDropRow(-1, dropOperation: .on)
//                // drag from Finder
//                return [.copy]
//            }
//        }
        return []
    }
    
    func tableView(_ tableView: NSTableView, acceptDrop info: NSDraggingInfo, row: Int, dropOperation: NSTableView.DropOperation) -> Bool {
        // the result var
        var result = false
        // the array to hold external dragged Urls
        var urls = [URL]()
        
        // guess an appropriate point
        let dropPoint = viewController.preferredItemLocation()
        
        // scan the dragging pasteboard for allowed classes, URLs that is
        info.enumerateDraggingItems(options: .concurrent,
                                    for: tableView,
                                    classes: [NSURL.self],
                                    searchOptions: [:]) { (item, _, _) in
                                        if let url = item.item as? URL {
//                                            print("url: \(url.lastPathComponent)")
                                            urls.append(url)
                                        }
        }

        if !urls.isEmpty {
            // external dragged objects
            result = true
            
            // add urls at dropped point
            viewController.addUrls(urls, at: dropPoint, alignToGrid: true)
        }
        
        return result

    }
    
}

// MARK: - Table View delegate

extension ListViewController: TableViewDelegate {
    
    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        // get our custom row view from the list manager
        return listViewManager.rowView
        
    }
    
    func tableView(_ tableView: NSTableView, didAdd rowView: NSTableRowView, forRow row: Int) {
        if let rowView = rowView as? InvisibleButtonsTableRowView {
            // set up our custom row view
            rowView.setupRow()
        }
    }
    
    func tableView(_ tableView: TableView, willChangeSortDescriptors newSortDescriptors: [NSSortDescriptor]) {
        // sync table sort with the controller
        hideFoldersController.sortDescriptors = newSortDescriptors
    }
    
    func tableView(_ tableView: NSTableView, rowActionsForRow row: Int, edge: NSTableView.RowActionEdge) -> [NSTableViewRowAction] {
        let hideFolder = objects[row]
        switch edge {
        case .trailing:
            let removeRowAction = NSTableViewRowAction(style: .destructive,
                                                       title: NSLocalizedString("Remove", comment: "Remove")) { action, row in
                self.remove(self.objects[row])
            }
            removeRowAction.image = #imageLiteral(resourceName: "xMark")  // NSImage(named: NSImage.stopProgressTemplateName) //removeTemplateName)
            return hideFolder.couldBeDeleted ? [removeRowAction] : []
        case .leading:
            var actions: [NSTableViewRowAction] = []
            guard hideFolder.resolved else { return actions }
            
            let hideOrShowRowAction = NSTableViewRowAction(style: .regular,
                                                           title: hideFolder.hidden ? NSLocalizedString("Show", comment: "Show") : NSLocalizedString("Hide", comment: "Hide")) { action, row in
                if hideFolder.hidden {
                    self.show(self.objects[row])
                } else {
                    self.hide(self.objects[row])
                }
                tableView.rowActionsVisible = false
            }
            hideOrShowRowAction.image = hideFolder.hidden ? #imageLiteral(resourceName: "eye") : #imageLiteral(resourceName: "eyeSlash")
//            NSImage(named: NSImage.homeTemplateName) :
//            NSImage(named: NSImage.infoName)

            actions.append(hideOrShowRowAction)
            
            if hideFolder.couldBeRevealed {
                let revealRowAction = NSTableViewRowAction(style: .regular,
                                                                title: NSLocalizedString("Reveal", comment: "Reveal")) { action, row in
                    self.reveal(self.objects[row])
                    tableView.rowActionsVisible = false
                }
                revealRowAction.image = #imageLiteral(resourceName: "magnifyingGlass") // NSImage(named: NSImage.revealFreestandingTemplateName)
//                revealRowAction.image?.size = CGSize(width: 64, height: 64)
                revealRowAction.backgroundColor = .systemTeal
                actions.append(revealRowAction)
            }
            
            return actions
            
//            let hideRowAction = NSTableViewRowAction(style: .regular,
//                                                          title: NSLocalizedString("Hide", comment: "Hide")) { action, row in
//                self.hide(self.objects[row])
//            }
//            let showRowAction = NSTableViewRowAction(style: .regular,
//                                                          title: NSLocalizedString("Show", comment: "Show")) { action, row in
//                self.show(self.objects[row])
//            }
//            return hideFolder.couldBeRevealed ? [hideOrShowRowAction,
//                                                 revealRowAction] : []
        @unknown default:
            return []
        }
    }
    
}

extension ListViewController: ListViewManagerDataSource {
    // just conform to protocol
}

