//
//  HideFolder+CoreDataProperties.swift
//  Hide Folders
//
//  Created by Erne on 25-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation
import CoreData

extension HideFolder {
    struct SubEntity {
        static let name = "HideFolder"
    }

    @nonobjc public class func fetchRequest() -> NSFetchRequest<HideFolder> {
        return NSFetchRequest<HideFolder>(entityName: SubEntity.name);
    }

    @NSManaged public var index: Int16
    @NSManaged public var selected: Bool
    @NSManaged public var originValue: NSValue?
    
    /**
     Override init to allow a default origin, not strictly necessary though.
     - parameter url
     The URL that will be represented by the Secret Folder object.
     - parameter context
     The Managed Object Context  into which the new item will be inserted.
     - parameter validate
     Flag to signal that a validation must be performed on the URL before creating the Secret Folder object.
     - parameter preventDuplicates
     Flag to signal that the URL should not alredy be represented in the passed Managed Object Context
     - returns
     A fully formed Secret Folder object or throws a Secret Folder Error if creation fails.
     */
    convenience init(with url: URL, insertInto context: NSManagedObjectContext, validate: Bool = false, preventDuplicates: Bool = false) throws {
        if let entity = NSEntityDescription.entity(forEntityName: SubEntity.name, in: context) {
            try self.init(entity: entity, with: url, insertInto: context, preventDuplicates: preventDuplicates)
            origin = NSMakePoint(50, 50)
        } else {
            throw SecretFolder.ItemError.notWritable(.entity)
        }
    }
    
}

// MARK: - Draggable protocol

extension HideFolder: DraggableClass {
    
    /**
     The origin point of the item icon in a free style collection view.
     */
    public var origin: NSPoint {
        get {
            return originValue?.pointValue ?? NSZeroPoint
        }
        set {
            originValue = NSValue(point: newValue)
        }
    }
    
    /**
     The order of the item in the view.
     */
    var zIndex: Int {
        get {
            return Int(index)
        }
        set {
            index = Int16(newValue)
        }
    }
    

}

