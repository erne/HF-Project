//
//  DocumentPreference+CoreDataProperties.swift
//  Hide Folders
//
//  Created by Erne on 18-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation
import CoreData

extension DocumentPreference {
    
    /**
     Name space for Document Preference entity
     */
    struct Entity {
        static let name = "DocumentPreference"
    }
 
    @nonobjc public class func fetchRequest() -> NSFetchRequest<DocumentPreference> {
        return NSFetchRequest<DocumentPreference>(entityName: Entity.name);
    }

    @NSManaged public var prefBlob: Data?
    @NSManaged public var prefBoolean: Bool
    @NSManaged public var prefInteger: NSNumber?
    @NSManaged public var prefName: String?
    @NSManaged public var prefPict: Data?
    @NSManaged public var prefString: String?
    @NSManaged public var prefType: String?

    // MARK: - Private methods
    
    /**
     Class utility method to retrieve a preference object from document preferences.
     - parameter forType
     A string identifying the type of the preference.
     - parameter withName
     A string identifying the name of the preference.
     - parameter inManagedObjectContext
     The managed object context into which operate, this parameter must not be nil.
     - returns
     The DocumentPreference object stored into document preferences.
     */
    private class func fetchPreference(forType type: String, withName name: String, inManagedObjectContext context: NSManagedObjectContext) -> DocumentPreference? {
        // the object to return
        var docPref: DocumentPreference? = nil
        
        // set up the fetch request
        let request = NSFetchRequest<DocumentPreference>(entityName: Entity.name)
        let predicate = NSPredicate(format: "%K = %@ AND %K = %@", #keyPath(prefType), type, #keyPath(prefName), name)
        request.predicate = predicate
        
        // execute the fetch
        do {
            let prefs = try context.fetch(request)
            
            if prefs.count == 0 {
                // no matching preference object, create new one
                docPref = NSEntityDescription.insertNewObject(forEntityName: Entity.name, into: context) as? DocumentPreference
                docPref?.prefType = type
                docPref?.prefName = name
            } else {
                docPref = prefs.first
            }
            
            return docPref
            
        } catch {
            // something wrong
            print("Error fetching prefs \(error)")
        }
        
        return docPref
        
    }
    
    // set a value into the appropriate preference object
    private class func setValue(value: Any?, forKey key: String, andType type: String, withName name: String, inManagedObjectContext context: NSManagedObjectContext) {
        // first get the appropriate preference object
        guard let docPref = DocumentPreference.fetchPreference(forType: type, withName: name, inManagedObjectContext: context) else { return }
        
        // set the value !! CRASHES WITH NIL VALUES !!
        docPref.setValue(value, forKey: key)
    
    }

    // get a value from the appropriate preference object
    private class func value<T>(forKey key: String, andType type: String, withName name: String, defaultValue: T?, inManagedObjectContext context: NSManagedObjectContext) -> T? {
        // first get the appropriate preference object
        guard let docPref = DocumentPreference.fetchPreference(forType: type, withName: name, inManagedObjectContext: context) else { return defaultValue }
        
        // get the value
        return (docPref.value(forKey: key) as? T) ?? defaultValue
        
    }
    
    // MARK: - Public methods
    
    // set a string preference
    public class func setString(_ string: String?, forType type: String, withName name: String, inManagedObjectContext context: NSManagedObjectContext) {
        // first get the appropriate preference object
        guard let docPref = DocumentPreference.fetchPreference(forType: type, withName: name, inManagedObjectContext: context) else { return }
        
        // allow even a nil string
        docPref.prefString = string
    }
    
    // get a string preference
    public class func string(forType type: String, withName name: String, defaultValue: String? = nil, inManagedObjectContext context: NSManagedObjectContext) -> String? {
        return DocumentPreference.value(forKey: #keyPath(prefString), andType: type, withName: name, defaultValue: defaultValue, inManagedObjectContext: context)
    }

    // set an integer preference
    public class func setInteger(_ integer: Int?, forType type: String, withName name: String, inManagedObjectContext context: NSManagedObjectContext) {
        // first get the appropriate preference object
        guard let docPref = DocumentPreference.fetchPreference(forType: type, withName: name, inManagedObjectContext: context) else { return }
        
        // allow even a nil integer
        docPref.prefInteger = (integer != nil) ? NSNumber(value: integer!) : nil
    }
    
    // get an integer preference
    public class func integer(forType type: String, withName name: String, defaultValue: Int? = nil, inManagedObjectContext context: NSManagedObjectContext) -> Int? {
        return DocumentPreference.value(forKey: #keyPath(prefInteger), andType: type, withName: name, defaultValue: defaultValue, inManagedObjectContext: context)
    }
    
    // set a boolean preference
    public class func setBool(_ bool: Bool, forType type: String, withName name: String, inManagedObjectContext context: NSManagedObjectContext) {
        // allow even a nil bool
        DocumentPreference.setValue(value: bool as Any, forKey: #keyPath(prefBoolean), andType: type, withName: name, inManagedObjectContext: context)
    }
    
    // get a boolean preference
    public class func bool(forType type: String, withName name: String, defaultValue: Bool = false, inManagedObjectContext context: NSManagedObjectContext) -> Bool {
        return DocumentPreference.value(forKey: #keyPath(prefBoolean), andType: type, withName: name, defaultValue: defaultValue, inManagedObjectContext: context) ?? defaultValue
    }
    
    // set an image preference
    public class func setImage(_ image: NSImage?, forType type: String, withName name: String, inManagedObjectContext context: NSManagedObjectContext) {
        // first get the appropriate preference object
        guard let docPref = DocumentPreference.fetchPreference(forType: type, withName: name, inManagedObjectContext: context) else { return }
        
        // allow even a nil image
        docPref.prefPict = image?.tiffRepresentation
    }
    
    // get an image preference
    public class func image(forType type: String, withName name: String, defaultValue: NSImage? = nil, inManagedObjectContext context: NSManagedObjectContext) -> NSImage? {
        let tiffRepresentation: Data? = nil
        if let tiffRepresentation = DocumentPreference.value(forKey: #keyPath(prefPict), andType: type, withName: name, defaultValue: tiffRepresentation, inManagedObjectContext: context) {
            // we got tiff data, use them to create the image
            return NSImage(data: tiffRepresentation)
        }
        return defaultValue
    }
    
    // set a data preference
    public class func setData(_ data: Data?, forType type: String, withName name: String, inManagedObjectContext context: NSManagedObjectContext) {
        // first get the appropriate preference object
        guard let docPref = DocumentPreference.fetchPreference(forType: type, withName: name, inManagedObjectContext: context) else { return }

        // allow even a nil data
        docPref.prefBlob = data
    }
    
    // get a data preference
    public class func data(forType type: String, withName name: String, defaultValue: Data? = nil, inManagedObjectContext context: NSManagedObjectContext) -> Data? {
        return DocumentPreference.value(forKey: #keyPath(prefBlob), andType: type, withName: name, defaultValue: defaultValue, inManagedObjectContext: context)
    }

}
