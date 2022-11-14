//
//  HiddenObserver.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 16-07-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 Helper class to observe the hidden state of a secret folder.
 */
class HiddenObserver: Observer {
    // the handler to execute whenever the hidden state changes
    let hiddenHandler: (Bool) -> ()
    
    /**
     Create the observer.
     - parameter observed
     The Secret Folder object to observe.
     - parameter handler
     The code to execute whenever the hidden state changes, passing the new state as parameter.
     - returns
     The Observer.
     */
    init(_ observed: SecretFolder, handler: @escaping (Bool) -> ()) {
        self.hiddenHandler = handler
        super.init(for: observed,
                   keyPath: SecretFolder.Key.hidden) { (_, change) in
                    if let hidden = change as? Bool {
                        handler(hidden)
                    }
        }
    }
    
}

//class HiddenObserver: NSObject {
//    // observation context
//    var itemHiddenContext = 0
//    // the secret folder object to observe
//    let observed: SecretFolder
//    // the handler to execute whenever the hidden state changes
//    let handler: (Bool) -> ()
//    
//    /**
//     Create the observer.
//     - parameter observed
//     The Secret Folder object to observe.
//     - parameter handler
//     The code to execute whenever the hidden state changes, passing the new state as parameter.
//     - returns
//     The Observer.
//     */
//    init(_ observed: SecretFolder, handler: @escaping (Bool) -> ()) {
//        self.observed = observed
//        self.handler = handler
//        super.init()
//        observed.addObserver(self,
//                             forKeyPath: HideFolder.Key.hidden,
//                             options: .new,
//                             context: &itemHiddenContext)
//    }
//    
//    deinit {
//        // clear observation when destroyed
////        print("observer for \(observed.name) gone")
//        observed.removeObserver(self,
//                                forKeyPath: SecretFolder.Key.hidden)
//    }
//    
//    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
//        if context == &itemHiddenContext,
//            let hidden = change?[.newKey] as? Bool {
//            // call the handler
//            handler(hidden)
//        }
//    }
//    
//}
