//
//  SecretFolder+Utilities.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 03-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation
import CoreData

// MARK: URL extensions 

extension URLResourceValues {
    /**
     true if the url resources represent a directory but not a bundle or package.
     */
    var isDirectoryButNotPackage: Bool {
        guard let isDirectory = isDirectory else { return false }
        if isDirectory {
            if let isPackage = isPackage {
                return !isPackage
            }
            return true
        }
        return false
    }
}

extension URLResourceKey {
    /**
     Custom URL resource key holding info about content items count.
     */
    static let folderContentsCount = URLResourceKey("SFFolderContentsCount")
    /**
     Custom URL resource key holding info about content nested items count.
     */
    static let totalFolderContentsCount = URLResourceKey("SFTotalFolderContentsCount")
}

extension URL {
    /**
     Get the URL bookmark data with the resources Secret Folder is more interested in, which is name and hidden status.
     */
    var secretFolderBookmarkData: Data? {
        do {
            return try bookmarkData(options: .suitableForBookmarkFile, includingResourceValuesForKeys: [.localizedNameKey, .isHiddenKey])
        } catch {
            print("can't get bookmark data: \(error)")
            return nil
        }
    }
    
    /**
     Get theURL resources needed by Secret Folder.
     */
    var secretFolderResources: URLResourceValues? {
        do {
            return try resourceValues(forKeys: [.localizedNameKey,
                                                .customIconKey,
                                                .effectiveIconKey,
                                                .isHiddenKey,
                                                .isDirectoryKey,
                                                .isPackageKey,
                                                .creationDateKey,
                                                .contentModificationDateKey,
                                                .fileSizeKey,
                                                .totalFileAllocatedSizeKey,
                                                .localizedTypeDescriptionKey,
                                                .pathKey,
                                                .volumeURLKey])
        } catch {
            print("can't get folder resources: \(error)")
            return nil
        }
    }
    
    /**
     Get the useful resources as a [String: Any] dictionary aka SecretFolder.Info.
     */
    var secretFolderInfo: SecretFolder.Info? {
        if let resources = secretFolderResources {
            do {
                var fileInfo = resources.allValues
                if let isDirectory = resources.isDirectory,
                    isDirectory {
                    // a directory, check for packages
                    if let isPackage = resources.isPackage,
                        isPackage {
                        // calculate size of package
                        let fileManager = FileManager()
                        if let enumerator = fileManager.enumerator(at: self,
                                                                   includingPropertiesForKeys: [.fileSizeKey,
                                                                                                .totalFileAllocatedSizeKey]) {
                            var totSize = Int64(0)
                            var totAllocatedSize = Int64(0)
                            try enumerator.forEach { element in
                                guard let url = element as? URL else { return }
                                let resourceValues = try url.resourceValues(forKeys: [.fileSizeKey,
                                                                                      .totalFileAllocatedSizeKey])
                                if let size = resourceValues.fileSize,
                                    let allocatedSize = resourceValues.totalFileAllocatedSize {
                                    totSize += Int64(size)
                                    totAllocatedSize += Int64(allocatedSize)
                                }
                            }
                            fileInfo[.fileSizeKey] = totSize
                            fileInfo[.totalFileAllocatedSizeKey] = totAllocatedSize
                        }
                    } else {
                        // for folders we want some additional info to store in the dictionary
                        
                        // get the visible items contained at the first level of the folder into an array
                        let fileManager = FileManager()
                        let directoryContents = try fileManager.contentsOfDirectory(at: self, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
                        // store the count of objects in the array in the dictionary using our custom key
                        fileInfo[.folderContentsCount] = directoryContents.count
                        
                        // get an enumerator for all visible items contained in the folder AND all its nested subfolders, ignoring package bundles contents
                        let enumerator = fileManager.enumerator(at: self, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles, .skipsPackageDescendants], errorHandler: nil)
                        // count them
                        var count = 0
                        while let _ = enumerator?.nextObject() {
                            count += 1
                        }
                        // store the count in the dictionary using our custom key
                        fileInfo[.totalFolderContentsCount] = count
                    }
                }
                
                return fileInfo

            } catch {
                print("can't get folder info: \(error)")
                return nil
            }
        }
        
        return nil
    }
    
}

/**
 Extension to the base core data entity to manage hideable items, here we declare the convenience methods and computed vars conferring behavior to the entity.
 */
extension SecretFolder {
    
    // MARK: - class constants
    
    static fileprivate let missingFileIcon = NSImage(named: NSImage.Name("MissingFile"))
    static let invisibleAlpha = CGFloat(0.50)
    
    public typealias Info = [URLResourceKey : Any]
    
    struct Key {
        static let name = "name"
        static let listIcon = "listIcon"
        static let hidden = "hidden"
    }
    
    // MARK: - class methods
    
    // Separate paths declaration since overriding is not supported on extensions
    class func keyPathsForValuesAffectingHidden() -> Set<String> {
        // the hidden and fileInfo properties can trigger a change to the canDelete property
        return Set([#keyPath(fileInfo)])
    }

    class func keyPathsForValuesAffectingCanDelete() -> Set<String> {
        // the hidden and fileInfo properties can trigger a change to the canDelete property
        return Set([#keyPath(fileInfo)])
//        return Set([#keyPath(hidden),
//                    #keyPath(fileInfo)])
    }
    
    class func keyPathsForValuesAffectingListIcon() -> Set<String> {
        // the hidden and fileInfo properties can trigger a change to the listIcon property
        return Set([#keyPath(fileInfo)])
//        return Set([#keyPath(hidden),
//                    #keyPath(fileInfo)])
    }
    
    class func keyPathsForValuesAffectingName() -> Set<String> {
        // the fileInfo property can trigger a change to the fileName property
        return Set([#keyPath(fileInfo)])
    }
    
    class func keyPathsForValuesAffectingIcon() -> Set<String> {
        // the fileInfo property can trigger a change to the icon property
        return Set([#keyPath(fileInfo)])
    }
    
    class func keyPathsForValuesAffectingBigIcon() -> Set<String> {
        // the fileInfo property can trigger a change to the bigIcon property
        return Set([#keyPath(fileInfo)])
    }
    
    class func keyPathsForValuesAffectingInfoString() -> Set<String> {
        // the fileInfo property can trigger a change to the infoString property
        return Set([#keyPath(fileInfo)])
    }

    /**
     Check if the passed URL is suitable for being treated as a Secret Folder, will throw a SecretFolder.ItemError if the URL is not valid.
     - parameter url
     The URL to validate.
     - parameter context
     The Managed object context where the Secret Folder should be inserted.
     - parameter preventDuplicates
     Prevent insertion of an URL already existing in the passed context.
     */
    public class func validateUrl(_ url: URL, in context: NSManagedObjectContext, preventDuplicates: Bool = true) throws {
        
        // declare the error var
        var error: SecretFolder.ItemError?
        
        // retrieve useful resources
        let resources = try url.resourceValues(forKeys: [.isVolumeKey,
                                                         .isWritableKey,
                                                         .nameKey])
        
        // the file name, computed on demand
        var fileName: String {
            return resources.name ?? Localizable.unknown.localizedString(lowercased: true)
        }
        
        if let isVolume = resources.isVolume,
            isVolume {
            // can't hide an entire volume
            error = .notWritable(.isVolume(fileName))
        }
        
        if error == nil {
            // check permissions
            if let isWritable = resources.isWritable,
                !isWritable {
                // the URL file is read only
                error = .notWritable(.permissions(fileName))
            }
        }
        
        if error == nil,
            preventDuplicates,
            try urlExists(url, in: context) {
            // check for duplicates
            error = .alreadyIncluded(fileName)
        }
        
        if error == nil {
            // check forbidden locations
            // the URL representing the Secret Folder app
            var parentUrl = Bundle.main.bundleURL.standardizedFileURL
            
            // prevent hiding the Hide Folders application
            if parentUrl == url {
                
                error = .containsApp(fileName)
            
            } else {
                
                let rootUrl = URL(fileURLWithPath: "/")
                
                repeat {
                    // can't hide a folder in the containing hierarchy of the app
                    parentUrl = parentUrl.deletingLastPathComponent()
                    
                    if parentUrl == url {
                        error = .containsApp(fileName)
                        break
                    }
                    
                } while parentUrl != rootUrl
            }
            
        }
        
        if let error = error {
            throw error
        }

    }

    /**
     Check if the passed URL alredy exists in the passed managed object context.
     - parameter url
     The URL to check.
     - parameter context
     The Managed object context where the existence of url should be checked.
     - return true if a Secret Folder object represntig url already exists, can throw a fetch error.
     */
    public class func urlExists(_ url: URL, in context: NSManagedObjectContext) throws -> Bool {
        // check for duplicates
        let request = NSFetchRequest<SecretFolder>(entityName: Entity.name)
        let fetchResult = try context.fetch(request)
        for secretFolder in fetchResult {
            if let fileUrl = try? secretFolder.fileUrl(),
                url.standardizedFileURL == fileUrl.standardizedFileURL {
                return true
            }
        }
        return false
    }
    
    /**
     Check and throws a Secret Folder Error if the passed URL alredy exists in the passed managed object context.
     - parameter url
     The URL to check.
     - parameter context
     The Managed object context where the existence of url should be checked.
     */
    public class func preventDuplicate(url: URL, in context: NSManagedObjectContext) throws {
        if try urlExists(url, in: context) {
            // retrieve useful resources
            let resources = try url.resourceValues(forKeys: [.nameKey])
            // the file name
            let fileName = resources.name ?? NSLocalizedString("unknown", comment: "unknown")
            
            throw ItemError.alreadyIncluded(fileName)
        }
    }
    
    // MARK: - init
    
    /**
     Create a new Secret Folder object representing the passed URL and insert it into the passed managed object context, throws a Secret Folder Error on fail.
     - parameter entity
     The entity we should use to create the Secret Folder object, could be a subclass.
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
    convenience init(entity: NSEntityDescription, with url: URL, insertInto context: NSManagedObjectContext, validate: Bool = false, preventDuplicates: Bool = false) throws {
//        let urlResources = try? url.resourceValues(forKeys: [.volumeSupportsPersistentIDsKey, .volumeNameKey])
//        guard (urlResources?.volumeSupportsPersistentIDs ?? false),
        guard let data = url.secretFolderBookmarkData,
            let fileInfo = url.secretFolderInfo else
        { throw SecretFolder.ItemError.unsupportedVolume(itemName: url.lastPathComponent, volumeName: nil) } //urlResources?.volumeName) }

        if validate {
            try type(of: self).validateUrl(url, in: context, preventDuplicates: preventDuplicates)
        } else if preventDuplicates {
            try type(of: self).preventDuplicate(url: url, in: context)
        }
        
        self.init(entity: entity, insertInto: context)
        
        fileBookmark = data
        
        setup(info: fileInfo, for: url)
    }
    
    /**
     Create a new Secret Folder object representing the passed URL and insert it into the passed managed object context, throws a Secret Folder Error on fail.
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
    @objc convenience init(with url: URL, insertInto context: NSManagedObjectContext, validate: Bool = false, preventDuplicates: Bool = false) throws {
        // retireve the appropriate entity, SecretFolder in this case
        if let entity = NSEntityDescription.entity(forEntityName: Entity.name, in: context) {
            // and create the object
            try self.init(entity: entity, with: url, insertInto: context, validate: validate, preventDuplicates: preventDuplicates)
        } else {
            throw SecretFolder.ItemError.notWritable(.entity)
        }
    }
    
    // MARK: - override methods
    
    public override func awakeFromFetch() {
        super.awakeFromFetch()
        // make sure to refresh info on the main thread
        DispatchQueue.main.async {
            // refresh URL info here
            self.refreshUrlInfo()
        }
    }
    
    public override func awake(fromSnapshotEvents flags: NSSnapshotEventType) {
        if flags == .undoDeletion {
            // make sure to refresh info on the main thread
            DispatchQueue.main.async {
                // refresh URL info here
                self.refreshUrlInfo()
            }
        }
    }
    
    public override func prepareForDeletion() {
        // dispose resources and file watcher
        cleanUp()
        super.prepareForDeletion()
    }

    // MARK: utility methods
    
    /**
     Construct and return an appropriate error for failed resolution, this will also set the resolved var to false.
     - parameter invalidData
     Optional flag to signal error is due to malformed Secret Folder object data.
     - returns
     The appropriate error.
     */
    private func resolutionError(invalidData: Bool = false) -> SecretFolder.ItemError {
        // unable to resolve the URL
        setItemResolved(false)
        
        if invalidData {
            return .invalidData
        }
        
        return .cantBeResolved(itemName: name, volumeName: availableVolumeName)
    }
    
    
    // MARK: - functional methods
    
    /**
     Get a fresh file info dictionary use it to set up our Secret Folder object, should always be called from main thread.
     - parameter url
     The URL that our Secret Folder object represents.
     */
    func setInfo(for url:URL) {
        // make sure we got an info dictionary
        guard let info = url.secretFolderInfo  else { return }
        // use it to set up the Secret Folder object
        setup(info: info, for: url)
    }
    
    /**
     Use the passed file info dictionary to set up our Secret Folder object.
     - parameter info
     The info dictionary holding the URL attributes.
     - parameter url
     The URL that our Secret Folder object represents.
     */
    func setup(info: SecretFolder.Info, for url:URL) {
        // this could affect the UI, make sure to run it on the main thread
        
        // Internal helper function to ensure thread safety
        func _setup(info: SecretFolder.Info, for url:URL) {
            guard Thread.isMainThread else { fatalError("Can't setup info outside the main thread") }
            
            self.disableUndoRegistration()
            self.createFileWatcher(for: url)
            // clear the cache so we get a blank slate
            self.clearCache()
            self.setItemResolved(true)
            self.fileInfo = info
            self.enableUndoRegistration()
        }
        
        if Thread.isMainThread {
            _setup(info: info, for: url)
        } else {
            DispatchQueue.main.async {
                _setup(info: info, for: url)
            }
        }
        
    }
    
    /**
     About to leave, dispose resources.
     */
    func cleanUp() {
        // stop the watcher
        fileWatcher?.stopWatching()
        fileWatcher = nil
    }

    /**
     Disable the core data undo, currently a no-op since our Managed Object Context undo is disabled by default.
     */
    func disableUndoRegistration() {
//        if let enabled = managedObjectContext?.undoManager?.isUndoRegistrationEnabled,
//            enabled {
//            managedObjectContext?.processPendingChanges()
//            managedObjectContext?.undoManager?.disableUndoRegistration()
//        }
    }
    
    /**
     Enable the core data undo, currently a no-op since our Managed Object Context undo is disabled by default.
     */
    func enableUndoRegistration() {
//        if let enabled = managedObjectContext?.undoManager?.isUndoRegistrationEnabled,
//            !enabled {
//            managedObjectContext?.processPendingChanges()
//            managedObjectContext?.undoManager?.enableUndoRegistration()
//        }
    }
    
    /**
     Make sure our info is up to date, should always be called from main thread
     */
    func refreshUrlInfo() {
        
        // make sure no undo get registered
        disableUndoRegistration()
        
        // get the fileURL, this could trigger some sandbox issue and eventually return a nil URL
        if let fileUrl = try? fileUrl(ignoreStale: true) {
            // update all object data
            setInfo(for: fileUrl)
        }
        
        enableUndoRegistration()
    }
    
    /**
     Remove all the cached info.
     */
    func clearCache() {
        
        // make sure no undo get registered
        disableUndoRegistration()
        
        // clear all the cached data
        cachedIcon = nil
        cachedBigIcon = nil;
        cachedListIcon = nil;
        cachedInfoString = nil;
        
        enableUndoRegistration()
        
        
    }
    
    /**
     Update the resolved flag, triggering appropriate observation if needed.
     */
    func setItemResolved(_ value: Bool) {
        // avoid unnecessary trigger
        if resolved != value {
            disableUndoRegistration()
            
            // make sure start with fresh slate
            clearCache()
            
            // trigger fileInfo observation
            willChangeValue(forKey: #keyPath(fileInfo))
            
            resolved = value
            
            didChangeValue(forKey: #keyPath(fileInfo))
            
            enableUndoRegistration()
        }
    }
    
    /**
     Crucial method, fulfill the Secret Folder mission of showing or hide an item in the Finder, can throw on failure.
     - parameter value
     true if we want too hide the item, false if we want to show it.
     - completionHandler
     A completion handler block to be executed when the operation has been performed, it will be passed the Secret Folder object.
     */
    func setHidden(_ value: Bool, completionHandler: ((SecretFolder) -> Void)?) throws {
        // avoid unnecessary work
        guard hidden != value else { return }

        // try to get our file URL, this could fail if some sandbox issue arise, avoid to trigger info update on stale
        let fileUrl = try self.fileUrl(ignoreStale: true)
        
        // stop watching
        fileWatcher?.stopWatching()
        
        // add or remove the dot in front of the file name
        var newPath = fileUrl.deletingLastPathComponent().path
        if value {
            // tricky here, prefix the file name with a dot.
            newPath = "\(newPath)/.\(fileUrl.lastPathComponent)"
        } else {
            var newName = fileUrl.lastPathComponent
            if newName.hasPrefix(".") {
                newName.remove(at: newName.startIndex)
            }
            newPath = "\(newPath)/\(newName)"
        }
        var dottedUrl = URL(fileURLWithPath: newPath)
        try FileManager().moveItem(at: fileUrl, to: dottedUrl)
        
        // set hidden resource on renamed file since isHidden is not set correctly on dotted files
        var resourceValues = URLResourceValues()
        resourceValues.isHidden = value
        try dottedUrl.setResourceValues(resourceValues)
        
        // update var
        hidden = value
        
        // refresh the bookmark
        fileBookmark = dottedUrl.secretFolderBookmarkData
        
        // always refresh info on main thread
        DispatchQueue.main.async {
            self.refreshUrlInfo()
            // time to execute the completion handler, if any
            completionHandler?(self)
        }
        
    }
    
    /**
     The URL represented by this Secret Folder object, retrieved summoning it from the file bookmark data in our store.
     
     Also updates the file info if stale.
     
     Throws if bookmark could not be resolved.
     */
    func fileUrl(ignoreStale: Bool = false) throws -> URL {
        guard let fileBookmark = fileBookmark else
        { throw resolutionError(invalidData: true) }

        do {
            var stale = false
            let fileUrl = try URL(resolvingBookmarkData: fileBookmark, bookmarkDataIsStale: &stale)
            // make sure resolved is up to date
            setItemResolved(true)
            if stale,
                !ignoreStale {
                // make sure to set info on the main thread
                DispatchQueue.main.async {
                    // update all object data
                    self.setInfo(for: fileUrl)
                }
            }
            return fileUrl
        } catch {
            // print("can't get file URL: \(error)")
        }
        
        // if we got here some error occurred
//        setItemResolved(false)
        throw resolutionError()
        
    }

    // MARK: - functional vars
    
    /**
     The URL represented by this Secret Folder object, retrieved summoning it from the file bookmark data in our store.
     
     Also updates the file info if stale.
     
     It is nil if bookmark could not be resolved.
     */
//    var fileUrl: URL? {
//        get {
//            if let fileBookmark = fileBookmark {
//                do {
//                    var stale = false
//                    if let fileUrl = try URL(resolvingBookmarkData: fileBookmark, bookmarkDataIsStale: &stale) {
//                        // make sure resolved is up to date
//                        setItemResolved(true)
//                        if stale {
//                            // update all object data
//                            setInfo(for: fileUrl)
//                        }
//                        return fileUrl
//                    }
//                } catch {
//                    // print("can't get file URL: \(error)")
//                }
//            }
//            // no luck
//            setItemResolved(false)
//            return nil
//        }
//    }
    
    /**
     Utility var to checking if the Secret Folder object resides in an available volume
     */
    var volumeAvailable: Bool? {
        guard let info = fileInfo,
        let volumeUrl = info[.volumeURLKey] as? URL else { return nil }  // no info
        
        return FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: [])?.contains(volumeUrl)
        
    }
    
    var volumeName: String? {
        guard let info = fileInfo,
            let volumeUrl = info[.volumeURLKey] as? URL else { return nil }  // no info
        return volumeUrl.lastPathComponent
    }
    
    var availableVolumeName: String? {
        if let volumeAvailable = volumeAvailable,
            !volumeAvailable {
            return self.volumeName
        }
        return nil
    }
    
    /**
     The hidden state of this Secret Folder object, computed from our file info, made dynamic to support observation.
     */
    @objc dynamic private(set) var hidden: Bool {
        get {
            var isHidden = false
            if let value = fileInfo?[.isHiddenKey] as? Bool {
                // get value from file info
                isHidden = value
            }
            return isHidden
        }
        set {
            // set the value in the file info
            fileInfo?[.isHiddenKey] = newValue
        }
    }
    


}


// MARK: - utilities

extension SecretFolder {
    
    // MARK: vars
    
    /**
     Secret Folder can be deleted only if it's either not hidden or not resolved.
     */
    @objc var canDelete:Bool {
        return !hidden || !resolved
    }
    
    /**
     The URL of the volume containing the URL represented by this Secret Folder.
     */
    @objc var volumeUrl: URL? {
        return fileInfo?[.volumeURLKey] as? URL
    }
    
    /**
     Secret Folder represents a folder but NOT a bundle.
     */
    @objc var isDirectory: Bool {
        guard let isDirectory = fileInfo?[.isDirectoryKey] as? Bool,
            isDirectory else { return false }
        guard let isPackage = fileInfo?[.isPackageKey] as? Bool else { return isDirectory }
        return !isPackage
    }
    
    @objc var name: String {
        var name = ""
        if let fileName = fileInfo?[.localizedNameKey] as? String {
            name = fileName
            if name.hasPrefix(".") {
                name.remove(at: name.startIndex)
            }
        }
        return name //fileInfo[.localizedNameKey] as? String ?? ""
    }
    
    /**
     The icon of the URL represented by this Secret Folder.
     */
    @objc var icon: NSImage? {
        
        return cachedIcon ?? {
            // We have no cached icon, build it now from our stored fileinfo dictionary
            disableUndoRegistration()
            
            // try to get the customized icon
            if let icon = (fileInfo?[.customIconKey] as? NSImage) ??
                (fileInfo?[.effectiveIconKey] as? NSImage),
                let missingFileIcon = SecretFolder.missingFileIcon {
                
                if resolved {
                    // URL is reachable, adopt its icon as is
                    cachedIcon = icon
                } else {
                    // we weren't able to resolve our URL to a valid file, let's put a question mark over the icon to represent this state
                    
                    // create a new icon image
                    let size = NSSize(width: 512, height: 512) //icon.size)
                    let processedIcon = NSImage(size: size)
                    
                    // draw into the icon
                    processedIcon.lockFocus()
                    let rect = NSMakeRect(0, 0, size.width, size.height)
                    icon.draw(in: rect, from: NSZeroRect, operation: .copy, fraction: 1.0)
                    
                    // draw the question mark icon
                    missingFileIcon.draw(in: rect, from: NSZeroRect, operation: .sourceOver, fraction: 1.0)
                    
                    processedIcon.unlockFocus()
                    cachedIcon = processedIcon
                }
            }
            
            enableUndoRegistration()
            
            return cachedIcon
            
            }()
        
    }
    
    /**
     The icon of the URL represented by this Secret Folder as it should be presented in the interface.
     */
    @objc var listIcon: NSImage? {
        
        return cachedListIcon ?? {
            // cache is empty, let's build the list icon
            disableUndoRegistration()
            
            // get our icon in the cache
            cachedListIcon = icon
            
            if hidden {
                // an hidden file icon should be dimmed,
                // create a new image
                
                if let icon = cachedListIcon {
                    let size = NSSize(width: 512, height: 512) //icon.size)
                    let dimmedIcon = NSImage(size: size)
                    dimmedIcon.lockFocus()
                    let rect = NSMakeRect(0, 0, size.width, size.height)
                    // draw a translucent icon into it
                    icon.draw(in: rect, from: NSZeroRect, operation: .copy, fraction: SecretFolder.invisibleAlpha)
                    dimmedIcon.unlockFocus()
                    // store it into the cache
                    cachedListIcon = dimmedIcon
                }
            }
            
            enableUndoRegistration()
            
            return cachedListIcon
            
            }()
        
    }
    
    /**
     An attributed string representing sensible info about the Secret Folder.
     */
    @objc var infoString: NSAttributedString? {
        
        return cachedInfoString ?? {
            guard let fileInfo = fileInfo else {return nil }
            
            // cache is empty, let's build the info string
            disableUndoRegistration()
            
            // init the mutable attributed string
            let infoString = NSMutableAttributedString()
            // init the offset to be used in tab indent
            var labelOffset = CGFloat(0.0)
            
            // set the label font attributes dictionary
            let labelFont = NSFont.boldSystemFont(ofSize: NSFont.smallSystemFontSize)
            let labelAttributes = [NSAttributedString.Key.font: labelFont,
                                   NSAttributedString.Key.foregroundColor: NSColor.controlTextColor]
            
            // set the info font attributes dictionary
            let infoFont = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
            let infoAttributes = [NSAttributedString.Key.font: infoFont,
                                  NSAttributedString.Key.foregroundColor: NSColor.controlTextColor]
            
            // create the attributed string for description
            // set up a date formatter
            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .full
            dateFormatter.timeStyle = .short
            dateFormatter.doesRelativeDateFormatting = true
            
            // create the info
            if let kind = fileInfo[.localizedTypeDescriptionKey] as? String {
                let label = Localizable.kind.localizedString() // NSLocalizedString("Kind:", comment: "Kind Label")
                let labelSize = label.size(withAttributes: labelAttributes)
                labelOffset = labelSize.width
                infoString.append(NSAttributedString(string: "\t\(label)", attributes: labelAttributes))
                infoString.append(NSAttributedString(string: "\t\(kind)\n", attributes: infoAttributes))
            }
            
            if let path = fileInfo[.pathKey] as? NSString {
                let label = Localizable.whereLabel.localizedString() // NSLocalizedString("Where:", comment: "Where Label")
                let labelSize = label.size(withAttributes: labelAttributes)
                labelOffset = max(labelOffset, labelSize.width)
                infoString.append(NSAttributedString(string: "\t\(label)", attributes: labelAttributes))
                infoString.append(NSAttributedString(string: "\t\(path.deletingLastPathComponent)\n\n", attributes: infoAttributes))
            }
            
            if let created = fileInfo[.creationDateKey] as? Date {
                let label = Localizable.created.localizedString() // NSLocalizedString("Created:", comment: "Created Label")
                let labelSize = label.size(withAttributes: labelAttributes)
                labelOffset = max(labelOffset, labelSize.width)
                infoString.append(NSAttributedString(string: "\t\(label)", attributes: labelAttributes))
                infoString.append(NSAttributedString(string: "\t\(dateFormatter.string(from: created))\n", attributes: infoAttributes))
            }
            
            if let modified = fileInfo[.contentModificationDateKey] as? Date {
                let label = Localizable.modified.localizedString() // NSLocalizedString("Modified:", comment: "Modified Label")
                let labelSize = label.size(withAttributes: labelAttributes)
                labelOffset = max(labelOffset, labelSize.width)
                infoString.append(NSAttributedString(string: "\t\(label)", attributes: labelAttributes))
                infoString.append(NSAttributedString(string: "\t\(dateFormatter.string(from: modified))\n\n", attributes: infoAttributes))
            }
            
            if isDirectory {
                // create folder specific info
                if let contentsCount = fileInfo[.folderContentsCount] as? NSNumber,
                    let totalContentsCount = fileInfo[.totalFolderContentsCount] as? NSNumber {
                    let label = Localizable.enclosedItems.localizedString() // NSLocalizedString("Enclosed Items:", comment: "Enclosed Items Label")
                    let labelSize = label.size(withAttributes: labelAttributes)
                    labelOffset = max(labelOffset, labelSize.width)
                    let contentsCountString = NumberFormatter.localizedString(from: contentsCount, number: .none)
                    let totalContentsCountString = NumberFormatter.localizedString(from: totalContentsCount, number: .none)
                    let includingString = Localizable.enclosedItemsDetails.localizedString() // NSLocalizedString("including nested", comment: "Enclosed Items details")
                    infoString.append(NSAttributedString(string: "\t\(label)", attributes: labelAttributes))
                    infoString.append(NSAttributedString(string: "\t\(contentsCountString) (\(totalContentsCountString) \(includingString))\n\n", attributes: infoAttributes))
                }
            } else {
                // create file specific info
                if let fileSize = fileInfo[.fileSizeKey] as? Int64,
                    let onDiskSize = fileInfo[.totalFileAllocatedSizeKey] as? Int64 {
                    let label = Localizable.size.localizedString() // NSLocalizedString("Size:", comment: "Enclosed Items Label")
                    let labelSize = label.size(withAttributes: labelAttributes)
                    labelOffset = max(labelOffset, labelSize.width)
                    let sizeString = ByteCountFormatter.string(fromByteCount:fileSize, countStyle: .file)
                    let onDiskSizeString = ByteCountFormatter.string(fromByteCount:onDiskSize, countStyle: .file)
                    let onDiskString = Localizable.sizeDetails.localizedString() // NSLocalizedString("on disk", comment: "Size details")
                    infoString.append(NSAttributedString(string: "\t\(label)", attributes: labelAttributes))
                    infoString.append(NSAttributedString(string: "\t\(sizeString) (\(onDiskSizeString) \(onDiskString))\n\n", attributes: infoAttributes))
                }
            }
            
            let firstTabLocation = labelOffset  // will be used for a right tab stop
            let secondTabLocation = firstTabLocation + " ".size(withAttributes: infoAttributes).width  // will be used for a left tab stop
            
            // init a paragraph object
            let infoParagraphStyle = NSParagraphStyle.default.mutableCopy() as! NSMutableParagraphStyle
            // insert appropriate tab stops
            let tabStops = [NSTextTab(textAlignment: .right, location: firstTabLocation),
                            NSTextTab(textAlignment: .left, location: secondTabLocation)]
            infoParagraphStyle.tabStops = tabStops
            // start at 0 left
            infoParagraphStyle.firstLineHeadIndent = CGFloat(0.0)
            // make sure wrapping lines indent correctly
            infoParagraphStyle.headIndent = secondTabLocation
            
            // set attributes for the info text
            infoString.addAttribute(.paragraphStyle, value: infoParagraphStyle, range: NSMakeRange(0, infoString.length))
            
            // cache the attributesd info
            cachedInfoString = NSAttributedString(attributedString: infoString)
            
            return cachedInfoString
            }()
        
    }
    
    @objc var itemsCountString: String {
        guard isDirectory else { return "" }
        
        let itemCount = (fileInfo?[.folderContentsCount] as? Int) ?? 0
        return Localizable.itemsCount(itemCount).localizedString()
        
//        // init an empty string
//        var countString = ""
//        
//        if isDirectory {
//            // for directories we should have a count entry in our file info
//            let itemCount = (fileInfo?[.folderContentsCount] as? Int) ?? 0
//            if (itemCount == 0) {
//                countString = NSLocalizedString("No items", comment: "No items")
//            } else {
//                countString = (itemCount == 1 ?
//                    NSLocalizedString("item", comment: "item") :
//                    NSLocalizedString("items", comment: "items"));
//                countString = "\(itemCount) \(countString)"
//            }
//            
//        }
//        
//        return countString;
    }
    
    var couldBeDeleted: Bool {
       !hidden || !resolved
    }
    
    var couldBeRevealed: Bool {
        resolved &&
            !(hidden &&
             !Preferences.makeItemsVisibleAtDoubleClick)
    }
    
    // MARK: methods
    
    /**
     Attempt to reveal the represented URL in a Finder window, throws a Secret Folder error on fail.
     */
    func reveal() throws {
        let fileUrl = try self.fileUrl()
        
        guard resolved, // can't reveal an inaccessible item
            !hidden  // we must be visibile to be revealed
            else {
                throw SecretFolder.ItemError.cantBeAccessed(name)
        }
        
        if !NSWorkspace.shared.selectFile(fileUrl.path, inFileViewerRootedAtPath: fileUrl.deletingLastPathComponent().path) {
            throw SecretFolder.ItemError.cantBeAccessed(name)
        }
    }
    
    /**
     Wrap the throwing reveal method in a simpler one that can be called via bindings.
     */
    func revealFile() {
        do {
            try reveal()
        } catch {
            print("can't reveal: \(error)")
        }
    }
    
    /**
     Attempt to open the represented URL in a Finder window, throws a Secret Folder error on fail.
     */
    func open() throws {
        let fileUrl = try self.fileUrl()

        guard resolved, // can't open an inaccessible item
            !hidden  // we must be visibile to be opened
            else {
                throw SecretFolder.ItemError.cantBeAccessed(name)
        }
        
        if !NSWorkspace.shared.open(fileUrl) {
            throw SecretFolder.ItemError.cantBeAccessed(name)
        }
        
        
    }
    
    /**
     Wrap the throwing open method in a simpler one that can be called via bindings.
     */
    func openFile() {
        do {
            try open()
        } catch {
            print("can't open: \(error)")
        }
    }
   
}

// MARK: - Filewatcher

extension SecretFolder: FileWatcherDelegate {
    /**
     Create a File Watcher to observe changes to the passed URL and store it in our instance var.
     - parameter url
     The URL to observe.
     */
    func createFileWatcher(for url: URL) {
        // make sure to clean up the watcher
        fileWatcher?.stopWatching()
        fileWatcher = nil
        // create a watcher for passed URL
        fileWatcher = FileWatcher(url: url, delegate: self)
        fileWatcher?.eventMask = [.attrib, .delete, .rename, .write]

//        if let fileWatcher = fileWatcher {
//            fileWatcher.stopWatching()
//            fileWatcher.url = url
//        } else {
//            // create a watcher for passed URL
//            fileWatcher = FileWatcher(url: url, delegate: self)
//            fileWatcher?.eventMask = [.attrib, .delete, .rename, .write]
//        }
        
        // delay start watching a bit to let watcher complete its thing, 
        DispatchQueue.main.async {
            self.fileWatcher?.startWatching()
        }
     }

    /**
     Our File Watcher detected an event.
     - parameter fileWatcher
     The calling file watcher.
     - parameter event
     The event detected
     - parameter url
     The URL for which the event was dtetected.
     */
    func fileWatcher(_ fileWatcher: FileWatcher, detected event: DispatchSource.FileSystemEvent, for url: URL) {
//        print(event)
        
        if event.contains(.delete) {
            // deletion could happen while some application is writing safely to URL, so check for its existence
            if FileManager().fileExists(atPath: url.path) {
                // file still there, bail out
                return
            } else {
                // file can't be found, remove it from our store in next cycle
                DispatchQueue.main.async {
                    self.managedObjectContext?.perform {
                        self.disableUndoRegistration()
                        self.managedObjectContext?.delete(self)
                        self.enableUndoRegistration()
                    }
                }
            }
        } else {
            // update info for the URL
            self.managedObjectContext?.perform {
                self.disableUndoRegistration()
                // make sure to refresh info on the main thread
                DispatchQueue.main.async {
                    // refresh URL info here
                    self.refreshUrlInfo()
                }
                self.enableUndoRegistration()
            }
        }
    }

}

// MARK: Error handling

extension SecretFolder {
    
    static let errorDomain = "secretFolderErrorDomain"
    static let errorNotification = "secretFolderErrorNotification"
    static let errorURL = "secretFolderErrorURL"
    static let errorObject = "secretFolderErrorObject"
    
    enum ItemError: Error {
        case invalidData
        case notWritable (WriteError)
        case alreadyIncluded (String)
        case containsApp (String)
        case cantBeCreated (String)
        case cantBeResolved (itemName: String, volumeName: String?)
        case unsupportedVolume (itemName: String, volumeName: String?)
        case cantBeAccessed (String)
        case hiddenGuard (String)
        case unresolvedHiddenGuard (itemName: String, volumeName: String?)
        case other (Error)
        
        enum WriteError {
            case entity
            case isVolume (String)
            case permissions (String)
            
            var localizedDescription: String {
                switch self {
                case .entity:
                    return NSLocalizedString("Invalid Entity.", comment: "Invalid Entity")
                case let .isVolume(itemName):
                    return String.localizedStringWithFormat(NSLocalizedString("The item “%@” is a volume, you can't hide a volume. Please add folders or files.", comment: "Item is Volume"), itemName)
                case let .permissions(itemName):
                    return String.localizedStringWithFormat(NSLocalizedString("The item “%@” can't be modified.", comment: "Item not Writable"), itemName)
                }
            }
        }
        
        var localizedDescription: String {
            switch self {
            case .invalidData:
                return NSLocalizedString("Invalid data", comment: "Invalid data")
            case let .notWritable(writeError):
                return writeError.localizedDescription
            case let .alreadyIncluded(itemName):
                return String.localizedStringWithFormat(NSLocalizedString("The item “%@” is already included", comment: "Item already included"), itemName)
            case let .containsApp(itemName):
                return String.localizedStringWithFormat(NSLocalizedString("The folder “%@” contains the “%@” application", comment: "Item contains App Message"), itemName, appName)
            case let .cantBeCreated(itemName):
                return String.localizedStringWithFormat(NSLocalizedString("The item “%@” can't be created", comment: "Item can't be created"), itemName)
            case let .cantBeResolved(itemName, volumeName),
                 let .unsupportedVolume(itemName, volumeName):
                if let _ = volumeName {
                    return String.localizedStringWithFormat(NSLocalizedString("The item “%@” can't be accessed", comment: "Item can't be accessed"), itemName)
                } else {
                    return String.localizedStringWithFormat(NSLocalizedString("The item “%@” can't be found", comment: "Item can't be found"), itemName)
                }
            case let .cantBeAccessed(itemName):
                return String.localizedStringWithFormat(NSLocalizedString("The item “%@” can't be found", comment: "Item can't be found"), itemName)
            case let .hiddenGuard(itemName):
                return String.localizedStringWithFormat(NSLocalizedString("The item “%@” is hidden", comment: "Item is hidden"), itemName)
            case let .unresolvedHiddenGuard(itemName, volumeName):
                if let _ = volumeName {
                    return String.localizedStringWithFormat(NSLocalizedString("The item “%@” is hidden but can't be accessed", comment: "Hidden item  can't be accessed"), itemName)
                } else {
                    return String.localizedStringWithFormat(NSLocalizedString("The item “%@” is hidden but can't be found", comment: "Hidden item can't be found"), itemName)
                }
            case let .other(error):
                return error.localizedDescription
            }
        }
        
        var localizedRecoverySuggestion: String? {
            switch self {
            case .invalidData:
                return NSLocalizedString("this item data is corrupted and can't be read, please remove it and try to add it again", comment: "corrupted data suggestion")
            case let .cantBeResolved(_, volumeName):
                if let volumeName = volumeName {
                    return String.localizedStringWithFormat(NSLocalizedString("please mount the “%@” volume and try again", comment: "mount volume suggestion"), volumeName)
                } else {
                    return NSLocalizedString("it may not be available anymore", comment: "item maybe deleted")
                }
            case let .unsupportedVolume(_, volumeName):
                return String.localizedStringWithFormat(NSLocalizedString("the “%@” volume format is not supported", comment: "volume format is not supported"), volumeName ?? "<unknown>")
            case .cantBeAccessed:
                return NSLocalizedString("it may be locked", comment: "may be locked")
            case .hiddenGuard:
                return NSLocalizedString("please make it visible and try again", comment: "make it visible suggestion")
            case let .unresolvedHiddenGuard(_, volumeName):
                if let volumeName = volumeName {
                    return String.localizedStringWithFormat(NSLocalizedString("please mount the “%@” volume and try again", comment: "mount volume suggestion"), volumeName)
                } else {
                    return NSLocalizedString("it may not be available anymore", comment: "item maybe deleted")
                }
            case let .other(error):
                return (error as NSError).localizedRecoverySuggestion
            default:
                return nil
            }
        }
        
    }
}

