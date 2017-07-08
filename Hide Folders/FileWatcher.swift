//
//  FileWatcher.swift
//  File Watcher
//
//  Created by Ernesto Giannotta on 02-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

protocol FileWatcherDelegate: AnyObject {
    func fileWatcher(_ fileWatcher: FileWatcher, detected event: DispatchSource.FileSystemEvent, for url: URL)
}

class FileWatcher: NSObject {
    var url: URL
    var eventMask: DispatchSource.FileSystemEvent = .all
    weak var delegate: FileWatcherDelegate?
    
    var mainQueue: DispatchQueue?
    var fileDescriptor: CInt?
    var source: DispatchSourceFileSystemObject?
//    var callback: (() -> Void)
    
    init(url: URL, delegate: FileWatcherDelegate) {
        self.url = url
        self.delegate = delegate
    }
    
    func startWatching() {
        guard source == nil, fileDescriptor == nil else { return }
        
        fileDescriptor = open(url.path, O_EVTONLY)
        if let fileDescriptor = fileDescriptor,
            fileDescriptor > 0 {
            let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fileDescriptor, eventMask: eventMask)

            source.setEventHandler {
                self.delegate!.fileWatcher(self, detected: self.source!.data, for: self.url)
            }

            source.setCancelHandler {
                close(self.fileDescriptor!)
                self.fileDescriptor = nil
                self.source = nil
            }
            
//            defer {
//                source.resume()
//            }
            
            self.source = source
            
            source.resume()
            
        }
        
        
//        if source == nil && fileDescriptor == nil {
//            fileDescriptor = open(url.path, O_EVTONLY)
//            if fileDescriptor != nil && fileDescriptor! > 0 {
//                source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fileDescriptor!, eventMask: eventMask)
//                source?.setEventHandler {
//                    self.delegate!.fileWatcher(self, detected: self.source!.data, for: self.url) }
//            }
//            
//            source?.setCancelHandler(handler: {
//                close(self.fileDescriptor!)
//                self.fileDescriptor = nil
//                self.source = nil
//            })
//            
//            source?.resume()
//            
//        }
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
