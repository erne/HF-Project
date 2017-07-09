//
//  CoreDataManager.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 10-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import CoreData

/**
 Utility class to handle the core data stack.
 */
final class CoreDataManager {
    
    // MARK: - Core Data stack

    init() {
        
        // observe the undo manager notifications to register automatic undo actions.
        NotificationCenter.default.addObserver(forName: .NSUndoManagerWillUndoChange, object: managedObjectContext.undoManager, queue: nil, using: { (notification) in
//            print("undo manager will undo \(notification)")
            self.enableUndoRegistration()
        })
        NotificationCenter.default.addObserver(forName: .NSUndoManagerDidUndoChange, object: managedObjectContext.undoManager, queue: nil, using: { (notification) in
//            print("undo manager did undo \(notification)")
            self.disableUndoRegistration()
       })
        
        NotificationCenter.default.addObserver(forName: .NSUndoManagerWillRedoChange, object: managedObjectContext.undoManager, queue: nil, using: { (notification) in
//            print("undo manager will redo \(notification)")
            self.enableUndoRegistration()
        })
        NotificationCenter.default.addObserver(forName: .NSUndoManagerDidRedoChange, object: managedObjectContext.undoManager, queue: nil, using: { (notification) in
//            print("undo manager did redo \(notification)")
            self.disableUndoRegistration()
        })

    }
    
    
    /** The managed object model for the application. This property is not optional. It is a fatal error for the application not to be able to find and load its model.
     */
    lazy var managedObjectModel: NSManagedObjectModel = {
        let modelURL = Bundle.main.url(forResource: "Hide_Folders", withExtension: "momd")!
        return NSManagedObjectModel(contentsOf: modelURL)!
    }()
    
    /**
     The persistent store coordinator for the application. This implementation creates and returns a coordinator, having added the store for the application to it. (The directory for the store is created, if necessary.) This property is optional since there are legitimate error conditions that could cause the creation of the store to fail.
     */
    lazy var persistentStoreCoordinator: NSPersistentStoreCoordinator = {
        let fileManager = FileManager.default
        var failError: NSError? = nil
        var shouldFail = false
        var failureReason = "There was an error creating or loading the application's saved data."
        
        // Make sure the application files directory is there
        do {
            let properties = try applicationDocumentsDirectory.resourceValues(forKeys: [URLResourceKey.isDirectoryKey])
            if !properties.isDirectory! {
                failureReason = "Expected a folder to store application data, found a file \(applicationDocumentsDirectory.path)."
                shouldFail = true
            }
        } catch  {
            let nserror = error as NSError
            if nserror.code == NSFileReadNoSuchFileError {
                do {
                    try fileManager.createDirectory(atPath: applicationDocumentsDirectory.path, withIntermediateDirectories: true, attributes: nil)
                } catch {
                    failError = nserror
                }
            } else {
                failError = nserror
            }
        }
        
        // Create the coordinator and store
        var coordinator: NSPersistentStoreCoordinator? = nil
        if failError == nil {
            coordinator = NSPersistentStoreCoordinator(managedObjectModel: self.managedObjectModel)
            let url = applicationDocumentsDirectory.appendingPathComponent("Hide_Folders.storedata")
            do {
                let options = [NSMigratePersistentStoresAutomaticallyOption: true, NSInferMappingModelAutomaticallyOption: true]
                try coordinator!.addPersistentStore(ofType: NSSQLiteStoreType, configurationName: nil, at: url, options: options)
            } catch {
                // Replace this implementation with code to handle the error appropriately.
                
                /*
                 Typical reasons for an error here include:
                 * The persistent store is not accessible, due to permissions or data protection when the device is locked.
                 * The device is out of space.
                 * The store could not be migrated to the current model version.
                 Check the error message to determine what the actual problem was.
                 */
                failError = error as NSError
            }
        }
        
        if shouldFail || (failError != nil) {
            // Report any error we got.
            if let error = failError {
                NSApplication.shared().presentError(error)
                fatalError("Unresolved error: \(error), \(error.userInfo)")
            }
            fatalError("Unsresolved error: \(failureReason)")
        } else {
            return coordinator!
        }
    }()
    
    /**
     We keep the preferences in a separate context.
     */
    public lazy var preferencesContext:NSManagedObjectContext = {
        // spawn a separate context for preferences
        let managedObjectContext = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        managedObjectContext.parent = self.privateManagedObjectContext
        // remove the undo manager since pre-Sierra it's added by default
        managedObjectContext.undoManager = nil
        
        return managedObjectContext
    }()
    
    /**
     The managed object context exposed to app use. This will run on the main queue.
     */
    public private(set) lazy var managedObjectContext: NSManagedObjectContext = {
        
        let managedObjectContext = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        managedObjectContext.parent = self.privateManagedObjectContext
        // add the undo manager since in Sierra it's no more added by default
        managedObjectContext.undoManager = UndoManager()
        // but disable it by default
        managedObjectContext.undoManager?.disableUndoRegistration()

        return managedObjectContext
        
    }()
    
    /**
     Private managed object context handling core data in a private queue.
     */
    private lazy var privateManagedObjectContext: NSManagedObjectContext = {
        
        let managedObjectContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        managedObjectContext.persistentStoreCoordinator = self.persistentStoreCoordinator
        // remove eventual undo manager since pre-Sierra OS adds one by default
        managedObjectContext.undoManager = nil
        
        return managedObjectContext
    
    }()
    
    // MARK: - Core Data Saving and Undo support
    
    /**
     Save the preferences.
     */
    func savePreferences() {
        preferencesContext.perform {
            do {
                if self.preferencesContext.hasChanges {
                    try self.preferencesContext.save()
                }
            } catch {
                print("couldn't save preferences: \(error)")
            }
            
            self.privateManagedObjectContext.perform {
                do {
                    if self.privateManagedObjectContext.hasChanges {
                        try self.privateManagedObjectContext.save()
                    }
                } catch {
                    print("couldn't save preferences: \(error)")
//                    let error = error as NSError
//                    // this should be performed on main thread, disable it for now
//                    //                    NSApplication.shared().presentError(error)
//                    completionHandler?(error)
                }
            }
        }
    }
    
    /**
     Commit changes.
     */
    func commit() -> Bool {
        return managedObjectContext.commitEditing()
    }
    
    /**
     Save data.
     */
    func save(completionHandler: ((_ error: NSError?) -> Void)? = nil) {
        
        // save data in the child context, will propagate changes to the parent context
        managedObjectContext.perform {
             
            do {
                if self.managedObjectContext.hasChanges {
                    try self.managedObjectContext.save()
                }
            } catch {
                let error = error as NSError
                completionHandler?(error)
            }
            
            // save data in the private context, will save changes to disk
            self.privateManagedObjectContext.perform {
                do {
                    if self.privateManagedObjectContext.hasChanges {
                        try self.privateManagedObjectContext.save()
                    }
                    completionHandler?(nil)
                } catch {
                    let error = error as NSError
                    completionHandler?(error)
                }
            }

        }

    }
    
    /**
     First try to commit, then try to save data to disk.
     */
    func commitAndSave() {
        // Performs the save action for the application, which is to send the save: message to the application's managed object context. Any encountered errors are presented to the user.
        if !commit() {
            NSLog("\(NSStringFromClass(type(of: self))) unable to commit editing before saving")
        } else {
            save()
        }
    }
    
    /**
     Performs the save action for the application.
     */
    @IBAction func saveAction(_ sender: AnyObject?) {
        commitAndSave()
    }
    
    /**
     Disable the undo registration for the main managed object  context.
     */
    func disableUndoRegistration() {
        if let undoManager = managedObjectContext.undoManager,
            undoManager.isUndoRegistrationEnabled {
            managedObjectContext.processPendingChanges()
            undoManager.disableUndoRegistration()
        }
    }
    
    /**
     Enable the undo registration for the main managed object  context.
     */
    func enableUndoRegistration() {
        if let undoManager = managedObjectContext.undoManager,
            !undoManager.isUndoRegistrationEnabled {
            managedObjectContext.processPendingChanges()
            undoManager.enableUndoRegistration()
        }
    }

    /**
     Register the passed action with the undo system.
     - parameter actionName
     The name of the registered undo action.
     - parameter target
     The target of the registered undo action.
     - parameter handler
     The undo action itself.
     */
    func registerUndo<T>(actionName: String, target: T, handler: @escaping (T) -> Void) where T: AnyObject{
        guard let undoManager = managedObjectContext.undoManager else { return }
        
        enableUndoRegistration()
        
        undoManager.registerUndo(withTarget: target, handler: handler)
        
        if undoManager.isUndoing {
            undoManager.setActionName(undoManager.undoActionName)
        } else {
            undoManager .setActionName(actionName)
        }
        
        undoManager.endUndoGrouping()
        
        disableUndoRegistration()
    }
    
    /**
     Perform the passed action after enabling the managed object context undo registration.
     - parameter actionName
     The name of the action being performed.
     - parameter action
     The action itself.
     */
    func performUndoableAction(actionName: String, action: @escaping () -> Void) {
        guard let undoManager = managedObjectContext.undoManager else { return }

        managedObjectContext.perform {
        
            self.enableUndoRegistration()
            
            undoManager.setActionName(actionName)
            
            action()
            
            undoManager.endUndoGrouping()
            
            self.disableUndoRegistration()

        }
        
    }
    
}
