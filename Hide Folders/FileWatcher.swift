//
//  FileWatcher.swift
//  File Watcher
//
//  Created by Ernesto Giannotta on 02-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

/**
 A delegate listening to file watcher event detection.
 */
protocol FileWatcherDelegate: AnyObject {
    func fileWatcher(_ fileWatcher: FileWatcher, detected event: DispatchSource.FileSystemEvent, for url: URL)
}

/**
 Watcher of the files, watcher of all.
 */
class FileWatcher: NSObject {
    /**
     The URL we intend to monitor.
     */
    var url: URL
    /**
     The events we're interested in.
     */
    var eventMask: DispatchSource.FileSystemEvent = .all
    /**
     The delegate handling the event detection.
     */
    weak var delegate: FileWatcherDelegate?
    
//    /**
//     
//     */
//    var mainQueue: DispatchQueue?
    /**
     The descriptor handling our URL.
     */
    private var fileDescriptor: CInt?
    /**
     The source watching for file events involving our URL.
     */
    private var source: DispatchSourceFileSystemObject?
    
    init(url: URL, delegate: FileWatcherDelegate) {
        self.url = url
        self.delegate = delegate
    }
    
    /**
     Set up watcher and watch.
     */
    func startWatching() {
        // if we already got source or descriptor, bail out
        guard source == nil, fileDescriptor == nil else { return }
        
        // create the file descriptor
        fileDescriptor = open(url.path, O_EVTONLY)
        if let fileDescriptor = fileDescriptor,
            fileDescriptor > 0 {
            
            // descriptor valid, create the source
            let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fileDescriptor, eventMask: eventMask)

            // tell the source to notify our delegate whenever an event is detected
            source.setEventHandler {
                self.delegate!.fileWatcher(self, detected: self.source!.data, for: self.url)
            }

            // tell the source to close the descriptor and destroy itself when watching canceled
            source.setCancelHandler {
                close(self.fileDescriptor!)
                self.fileDescriptor = nil
                self.source = nil
            }
            
            // store the source in our prop
            self.source = source
            
            // and begin watching
            source.resume()
            
        }
        
    }
    
    
    func stopWatching() {
        if let source = source {
            source.cancel()
        }
    }
    
    func suspendWatching() {
        if let source = source {
            source.suspend()
        }
    }

    func resumeWatching() {
        if let source = source {
            source.resume()
        }
    }

}
