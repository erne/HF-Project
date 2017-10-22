//
//  FileTreeWatcherThread.swift
//  Hide Folders
//
//  Created by Erne on 31-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa
import CoreServices

func synchronized<T>(_ lock: AnyObject, _ body: () throws -> T) rethrows -> T {
    objc_sync_enter(lock)
    defer { objc_sync_exit(lock) }
    return try body()
}

//C function pointer signature '(ConstFSEventStreamRef, UnsafeMutableRawPointer?, size_t, UnsafeMutableRawPointer, UnsafePointer<FSEventStreamEventFlags>?, UnsafePointer<FSEventStreamEventId>?) -> ()' (aka '(OpaquePointer, Optional<UnsafeMutableRawPointer>, Int, UnsafeMutableRawPointer, Optional<UnsafePointer<UInt32>>, Optional<UnsafePointer<UInt64>>) -> ()') is not compatible with expected type 'FSEventStreamCallback' (aka '@convention(c) (OpaquePointer, Optional<UnsafeMutableRawPointer>, Int, UnsafeMutableRawPointer, UnsafePointer<UInt32>, UnsafePointer<UInt64>) -> ()')

//func FileTreeWatcherEventStreamCallback(streamRef: OpaquePointer, clientCallBackInfo: UnsafeMutableRawPointer?, numEvents: size_t, eventPaths: UnsafeMutableRawPointer, eventFlags: UnsafePointer<FSEventStreamEventFlags>?, eventIds: UnsafePointer<FSEventStreamEventId>?) {
//
func FileTreeWatcherEventStreamCallback(streamRef: ConstFSEventStreamRef, clientCallBackInfo: UnsafeMutableRawPointer?, numEvents: size_t, eventPaths: UnsafeMutableRawPointer, eventFlags: UnsafePointer<FSEventStreamEventFlags>, eventIds: UnsafePointer<FSEventStreamEventId>) {
    if numEvents > 0,
        let clientCallBackInfo = clientCallBackInfo,
        let thread = Unmanaged<AnyObject>.fromOpaque(clientCallBackInfo).takeUnretainedValue() as? FileWatcherThread {
        
        thread.invokeChangeHandler()
    }
}

class FileWatcherThread: Thread {
    var paths: [String]                     // array of paths we're watching (as Strings)
    var handler: (() -> Void)?                // the block to invoke when we sense a change
    var fsEventStream: FSEventStreamRef?     // the FSEventStream that's informing us of changes
    
    /*
     Creates a new AAPLFileTreeWatcherThread that monitors the file subtree
     specified by the given path, and invokes the given "changeHandler" block
     each time a change in the file subtree is detected.
     
     Send -start to the returned instance to start watching the file system.
     Send -cancel to stop.
     (AAPLFileTreeWatcherThread inherits these API methods from NSThread.)
     */
    init(with path: String, changeHandler: @escaping () -> Void) {
        paths = [path]
        
        super.init()
        name = "FileWatcherThread"
        synchronized(self) {
            handler = changeHandler
        }
    }
    
    func invokeChangeHandler() {
        if let handler = handler {
            synchronized(self) {
                OperationQueue.main.addOperation(handler)
            }
        }
    }
    
    func detachChangeHandler() {
        synchronized(self) {
            handler = nil
        }
    }
    
    override func main() {
        autoreleasepool {
            
            // create our FSEventStream
            var context = FSEventStreamContext()
            context.version = 0
            context.info = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
            context.retain = nil
            context.release = nil
            context.copyDescription = nil
            fsEventStream = FSEventStreamCreate(kCFAllocatorDefault,
                                                FileTreeWatcherEventStreamCallback,
                                                &context,
                                                CFBridgingRetain(paths) as! CFArray,
                                                FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
                                                CFTimeInterval(1.0),
                                                UInt32(kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagWatchRoot | kFSEventStreamCreateFlagIgnoreSelf))
            if let stream = fsEventStream {
                // Schedule the fsEventStream on our thread's run loop.
                let runLoop = RunLoop.current
                let cfRunLoop = runLoop.getCFRunLoop()
                let runLoopMode = CFRunLoopMode.commonModes.rawValue as CFString
                FSEventStreamScheduleWithRunLoop(stream, cfRunLoop, runLoopMode)
                // Open the faucet.
                FSEventStreamStart(stream)
                // Run until we're asked to stop.
                while !isCancelled {
                    runLoop.run(until: Date(timeIntervalSinceNow: TimeInterval(0.25)))
                }
                // Shut off the faucet.
                FSEventStreamStop(stream)
                // Unschedule the fsEventStream on our thread's run loop.
                FSEventStreamUnscheduleFromRunLoop(stream, cfRunLoop, runLoopMode)
                // Invalidate and release fsEventStream.
                FSEventStreamInvalidate(stream)
                FSEventStreamRelease(stream)
                fsEventStream = nil
            }
            
        }
    }
    
}
