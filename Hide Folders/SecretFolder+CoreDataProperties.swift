//
//  SecretFolder+CoreDataProperties.swift
//  Hide Folders
//
//  Created by Erne on 18-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation
import CoreData

/**
 Extension to the base core data entity to manage hideable items, here we declare the dynamic vars reppresenting the core data attributes.
 */
extension SecretFolder {
    struct Entity {
        static let name = "SecretFolder"
    }
   
    @nonobjc public class func fetchRequest() -> NSFetchRequest<SecretFolder> {
        return NSFetchRequest<SecretFolder>(entityName: Entity.name);
    }

    @NSManaged public var fileBookmark: Data?
    @NSManaged public var fileInfo: SecretFolder.Info?
    @NSManaged public var resolved: Bool
    
}
