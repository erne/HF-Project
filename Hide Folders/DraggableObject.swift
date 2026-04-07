//
//  DraggableObject.swift
//  Hide Folders
//
//  Created by Erne on 20-02-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 Protocol for an object that can be dragged.
 */
protocol Draggable {
    var origin: NSPoint { get set }
    var name: String { get }
    var icon: NSImage? { get }
    var zIndex: Int { get set }
}

/**
 Class version of draggable protocol.
 */
protocol DraggableClass: AnyObject, Draggable {
    // re-declare vars necessary to acquire class behaviour, likely due to a bug in Swift 3 compiler.
    var origin: NSPoint { get set }
    var name: String { get }
    var icon: NSImage? { get }
    var zIndex: Int { get set }
}

/*
 An object that can be dragged.
 **/
struct DraggableObject: Draggable {
    var origin = NSMakePoint(0.0, 0.0)
    var name = "Untitled"
    var icon: NSImage? = nil
    var zIndex = 0
    
}
