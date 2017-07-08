//
//  SecretFolder+CoreDataClass.swift
//  Hide Folders
//
//  Created by Erne on 18-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation
import CoreData

/**
 The base core data entity to manage hideable items, here we declare useful stored vars.
 */
public class SecretFolder: NSManagedObject {

    internal var cachedIcon: NSImage?
    internal var cachedBigIcon: NSImage?
    internal var cachedListIcon: NSImage?
    internal var cachedInfoString: NSAttributedString?
    internal var fileWatcher: FileWatcher? //UKFileWatcher?
    
    deinit {
        cleanUp()
    }

}
