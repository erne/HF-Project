//
//  Observer.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 17-07-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 Helper class to observe keypath changes in an object.
 */
class Observer: NSObject {
    // observation context
    var observationContext = 0
    // the secret folder object to observe
    let observed: NSObject
    // the keypath to observe
    let keyPath: String
    // the handler to execute whenever the hidden state changes
    let handler: (Any?, Any?) -> ()
    
    /**
     Create the observer.
     - parameter observed
     The object to observe.
     - parameter keyPath
     The keypath whose changes we want to observe.
     - parameter handler
     The code to execute whenever the observed keypath changes, passing the new state as parameter.
     - returns
     The Observer.
     */
    init(for observed: NSObject, keyPath: String, handler: @escaping (Any?, Any?) -> ()) {
        self.observed = observed
        self.keyPath = keyPath
        self.handler = handler
        super.init()
        observed.addObserver(self,
                             forKeyPath: keyPath,
                             options: .new,
                             context: &observationContext)
    }
    
    deinit {
        // clear observation when destroyed
        //        print("observer for \(observed.name) gone")
        observed.removeObserver(self,
                                forKeyPath: keyPath)
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if context == &observationContext {
            // call the handler
            handler(object, change?[.newKey])
        }
    }
    
}
