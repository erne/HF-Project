//
//  DraggableObject.swift
//  Hide Folders
//
//  Created by Erne on 20-02-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

protocol Draggable {
    var origin: NSPoint { get set }
    var name: String { get }
    var icon: NSImage? { get }
    var zIndex: Int { get set }
}

protocol DraggableClass: class, Draggable {
    // re-declare vars necessary to acquire class behaviour, likely due to a bug in Swift 3 compiler.
    var origin: NSPoint { get set }
    var name: String { get }
    var icon: NSImage? { get }
    var zIndex: Int { get set }
}

struct DraggableObject: Draggable {
    var origin = NSMakePoint(0.0, 0.0)
    var name = "Untitled"
    var icon: NSImage? = nil
    var zIndex = 0
    
       
//    init(origin: NSPoint, name: String) {
//        self.origin = origin
//        self.name = name
//    }
    
//    // MARK: Pasteboard writing
//    
//    func writableTypes(for pasteboard: NSPasteboard) -> [String] {
//        return ["DraggableObject"]
//    }
//    
//    func pasteboardPropertyList(forType type: String) -> Any? {
//        let data = NSKeyedArchiver.archivedData(withRootObject: self)
//        return data
//    }
    
}
