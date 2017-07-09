//
//  Globals.swift
//  Hide Folders
//
//  Created by Erne on 15-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

let appName: String = {
    if let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String {
        return appName
    }
    if let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String {
        return appName
    }
    return "<appName>"
}()

/**
 Define a dictionary type to represent our data.
 */
public typealias DataDictionary = [String: Any]

/**
 Returns the Application Support folder URL for the current user.
 */
var applicationSupportUrl: URL {
    // assume this will never fail
    return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).last!
}

var applicationDocumentsDirectory: Foundation.URL = {
    // The directory the application uses to store the Core Data store file.
    return applicationSupportUrl.appendingPathComponent("Altomac").appendingPathComponent("Hide Folders")
    //This code uses a directory named "com.apple.toolsQA.CocoaApp_CD" in the user's Application Support directory.
    //        let urls = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
    //        let appSupportURL = urls[urls.count - 1]
    //        return appSupportURL.appendingPathComponent("com.apple.toolsQA.CocoaApp_CD")
}()

// MARK: - Links

struct Link {
    static let kAltomacSiteUrl = "http://www.altomac.com/"
    static let kHelpUrl = "http://www.apimac.com/help/hidefolders/"
    static let kSecureOrderFormUrl = "http://www.apimac.com/store/hide_folders"
    static let kAltomacStoreUrl = "http://www.apimac.com/store/hide_folders"

    enum UrlTag: Int {
        case altomacSite
        case help
        case secureOrderForm
        case altomacStore
        
        var url: URL? {
            var urlString = ""
            switch self {
            case .altomacSite:
                urlString = kAltomacSiteUrl
            case .help:
                urlString = kHelpUrl
            case .secureOrderForm:
                urlString = kSecureOrderFormUrl
            case.altomacStore:
                urlString = kAltomacStoreUrl
            }
            return URL(string: urlString)
        }
        
    }
    
    static func url(forTag tag: Int) -> URL? {
        return UrlTag(rawValue: tag)?.url
    }
    
    /**
     Open the URL represented by the tag:
     
     0 = Altomac Site
     
     1 = Help
     
     2 = Order form
     
     3 = Store
     */
    static func openUrl(forTag tag: Int) {
        if let urlTag = UrlTag(rawValue: tag) {
            openUrl(forTag: urlTag)
        }
    }
    
    static func openUrl(forTag urlTag: UrlTag) {
        if let url = urlTag.url {
            NSWorkspace.shared().open(url)
        }
    }
    
}

// MARK: Localization

/**
 Types adopting this protocol must provide a string representation in appropriate plural form
 */
protocol CountedLocalizedStringConvertible {
    /**
     The string representation of the type instance with appropriate plural form.
     - parameter count
     How many items involved.
     - parameter lowercased
     Flag to get the string in lower case.
     - returns
     The formatted localized string.
     */
    func countedLocalizedString(count: Int, lowercased: Bool) -> String
}

protocol LocalizedStringConvertible {
    func localizedString(lowercased: Bool) -> String
//    var localizedString: String { get }
    
}

/**
 Enum representing failable actions.
 */
enum Action: LocalizedStringConvertible, CountedLocalizedStringConvertible {
    case hide
    case show
    case open
    case reveal
    case add
    case remove
    case cleanUp
    
    var urlsAction: (([URL]) -> ())? {
        switch self {
        case .open:
            return { urls in
                NSWorkspace.shared().open(urls, withAppBundleIdentifier: nil, additionalEventParamDescriptor: nil, launchIdentifiers: nil)
            }
        case .reveal:
            return { urls in
                NSWorkspace.shared().activateFileViewerSelecting(urls)
            }
        default:
            return nil
        }
    }
    
    func localizedString(lowercased: Bool = false) -> String {
        switch self {
        case .hide:
            return NSLocalizedString("Hide", comment: "Hide")
        case .show:
            return NSLocalizedString("Show", comment: "Show")
        case .open:
            return NSLocalizedString("Open", comment: "Open")
        case .reveal:
            return NSLocalizedString("Reveal", comment: "Reveal")
        case .add:
            return NSLocalizedString("Add", comment: "Add")
        case .remove:
            return NSLocalizedString("Remove", comment: "Remove")
        case .cleanUp:
            return NSLocalizedString("Clean Up", comment: "Clean Up")
        }
    }
    
    /**
     The action name in past tense and with appropriate plural form.
     - parameter count
     How many actions are involved in the failure.
     - parameter lowercased
     Flag to get the string in lower case.
     - returns
     The formatted action name.
     */
    func countedLocalizedString(count: Int, lowercased: Bool = false) -> String {
        let localized: (format: String, comment: String) = {
            switch self {
            case .hide:
                return (format: "%d Hidden(s)", comment: "Hidden(s)")
            case .show:
                return (format: "%d Shown(s)", comment: "Shown(s)")
            case .open:
                return (format: "%d Opened(s)", comment: "Opened(s)")
            case .reveal:
                return (format: "%d Revealed(s)", comment: "Revealed(s)")
            case .add:
                return (format: "%d Added(s)", comment: "Added(s)")
            case .remove:
                return (format: "%d Removed(s)", comment: "Removed(s)")
            case .cleanUp:
                return (format: "%d Cleaned Up(s)", comment: "Cleaned Up(s)")
            }
        }()
        
        let string = String.localizedStringWithFormat(NSLocalizedString(localized.format, comment: localized.comment), count)
        return lowercased ? string.lowercased() : string
    }
    
}

/**
 Enum representing useful nouns, verbs and phrases.
 */
enum Localizable: LocalizedStringConvertible {
    case of
    case selection
    // MARK: - Version Check
    case lastChecked
    case newVersionAvailable (version: String)
    case enableCheck
    case enableCheckTip
    case disableCheck
    case disableCheckTip
    case newVersionDescription (newVersion: String, currentVersion: String)
    // MARK: - Registration
    case register
    case registerTip
    case unregister
    case unregisterTip
    // MARK: - Password
    case enterPassword
    case setPassword
    case passwordWindowTitle
    // MARK: - License agreement
    case licenseAgreementWindowTitle
    
    
    /**
     The localized string for the enum
     - parameter lowercased
     If true, the string will be returned in lower case.
     */
    func localizedString(lowercased: Bool = false) -> String {
        let string: String = {
            switch self {
            case .of:
                return NSLocalizedString("Of", comment: "Of")
            case .selection:
                return NSLocalizedString("Selection", comment: "Selection")
            // MARK: - Version Check
            case .lastChecked:
                return NSLocalizedString("Last checked", comment: "Last checked")
            case let .newVersionAvailable(version):
                return String.localizedStringWithFormat(NSLocalizedString("New version %@ available.", tableName: "Registration", comment: "New version available"), version)
            case .enableCheck:
                return NSLocalizedString("Enable Checking", tableName: "Registration", comment: "Enable Version Checking")
            case .enableCheckTip:
                return NSLocalizedString("Enable automatic check for updates", tableName: "Registration", comment: "Enable automatic check tooltip")
            case .disableCheck:
                return NSLocalizedString("Disable Checking", tableName: "Registration", comment: "Disable Version Checking")
            case .disableCheckTip:
                return NSLocalizedString("Disable automatic check for updates", tableName: "Registration", comment: "Disable automatic check tooltip")
            case let .newVersionDescription(newVersion, currentVersion):
                return String.localizedStringWithFormat(NSLocalizedString("New version is %@, you have %@.", tableName: "Registration", comment: "New version description"), newVersion, currentVersion)
                // MARK: - Registration
            case .register:
                return NSLocalizedString("Register", tableName: "Registration", comment: "Register")
            case .registerTip:
                return NSLocalizedString("Remove the registration license", tableName: "Registration", comment: "Remove the registration license")
            case .unregister:
                return NSLocalizedString("Unregister This Copy", tableName: "Registration", comment: "Unregister This Copy")
            case .unregisterTip:
                return NSLocalizedString("Remove the registration license", tableName: "Registration", comment: "Remove the registration license")
            // MARK: - Password
            case .enterPassword:
                return NSLocalizedString("Please enter the password:", comment: "Enter Password Caption")
            case .setPassword:
                return NSLocalizedString("Please enter the new password:", comment: "Enter New Password Caption")
            case .passwordWindowTitle:
                return NSLocalizedString("Hide Folders Password", comment: "Hide Folders Password")
            // MARK: - License Agreement
            case .licenseAgreementWindowTitle:
                return NSLocalizedString("License Agreement", comment:"License Agreement Window Title")
            }
        }()
        return lowercased ? string.lowercased() : string
    }
    
}

/**
 Enum representing useful pluralizable noun and verbs.
 */
enum Pluralizable: CountedLocalizedStringConvertible {
    case this
    case isVerb
    case it
    case following
    case item
    case could
    case available
    case selected
    
    /**
     The noun or verb in the appropriate plural form.
     - parameter count
     How many objects are involved in the sentence.
     - parameter lowercased
     Flag to get the string in lower case.
     - returns
     The formatted noun or verb.
     */
    func countedLocalizedString(count: Int, lowercased: Bool = false) -> String {
        let localized: (format: String, comment: String) = {
            switch self {
            case .this:
                return (format: "%d This(s)", comment: "This(s)")
            case .isVerb:
                return (format: "%d Is(s)", comment: "Is(s)")
            case .it:
                return (format: "%d It(s)", comment: "It(s)")
            case .following:
                return (format: "%d Following(s)", comment: "The following(s)")
            case .item:
                return (format: "%d Item(s)", comment: "Item(s)")
            case .could:
                return (format: "%d Could(s)", comment: "Could(s)")
            case .available:
                return (format: "%d Available(s)", comment: "Available(s)")
            case .selected:
                return (format: "%d Selected(s)", comment: "Selected(s)")
            }
        }()
        
        let string = String.localizedStringWithFormat(NSLocalizedString(localized.format, comment: localized.comment), count)
        return lowercased ? string.lowercased() : string
    }
}

// MARK: Defaults constants

//let kCheckedForLegacyData = "CheckForLegacyData"
//let kGeneralPane = "GeneralPane"
//let kUpdatesPane = "UpdatesPane"
//let kRegistrationPane = "RegistrationPane"
//let kTimesLaunched = "MenuIDS"  // hide this info with fake name
//let kShowWelcomeKey = "ShowWelcome"
//let kSelectedPaneKey = "SelectedPane"
//let kMakeItemsVisibleAtLaunchKey = "MakeItemsVisibleAtLaunch"
//let kMakeItemsInvisibleAtQuitKey = "MakeItemsInvisibleAtQuit"
//let kMakeItemsVisibleAtDoubleClickKey = "MakeItemsVisibleAtDoubleClick"
//let kAlternateRowsInItemsListKey = "AlternateRowsInItemsListKey"
//let kSortDescriptors = "SortDescriptors"
//let kAutoCheckForUpdates = "AutoCheckForUpdates"
//let kLastUpdatesCheck = "LastUpdatesCheck"

// MARK: - Legacy data constants

let kPassword = "kPassword"
let kWindowSet = "kWindowSet"
let kPosition = "kPosition"
let kLeft = "kLeft"
let kTop = "kTop"
let kDimension = "kDimension"
let kWidth = "kWidth"
let kHeight = "kHeight"
let kHowManyObjects = "kHowManyObjects"
let kShowInfo = "kShowInfo"
let kObjectsContainer = "kObjectsContainer"
let kObjectCanvas = "kObjectCanvas"
let kOptions = "kOptions"
let kIconSize = "kIconSize"
let kFont = "kFont"
let kFontSize = "kFontSize"
let kSnapToGrid = "kSnapToGrid"
let kKeepArranged = "kKeepArranged"
let kBackgroundColor = "kBackgroundColor"
let kBackGroundImageFile = "kBackGroundImageFile"
let kScrollImage = "kScrollImage"
let kHasBackgroundColor = "kHasBackgroundColor"
let kHasBackGroundImage = "kHasBackGroundImage"
let kScroll = "kScroll"
let kScrollLeft = "kScrollLeft"
let kScrollTop = "kScrollTop"
let kObjectList = "kObjectList"
let kShowBigPicture = "kShowBigPicture"
let kSortedColumn = "kSortedColumn"
let kColumnSortDirection = "kColumnSortDirection"
let kObjects = "kObjects"
let kReference = "kReference"
let kIndex = "kIndex"
let kDragObject = "kDragObject"
let kInterfaceid = "kInterfaceid"
let kFolderStatus = "kFolderStatus"
let kFolderKind = "kFolderKind"
let kFolderDirectory = "kFolderDirectory"
let kFolderPath = "kFolderPath"
let kFolderAliasRecord = "kFolderAliasRecord"
let kFolderTitle = "kFolderTitle"
let kFolderVisible = "kFolderVisible"
let kUIElements = "kUIElements"
let kStatusText = "kStatusText"
let kActionButtonCaption = "kActionButtonCaption"
let kActionButtonEnabled = "kActionButtonEnabled"
let kFolderInfo = "kFolderInfo"
let kCreationDate = "kCreationDate"
let kModificationDate = "kModificationDate"
let kFolderCreationDate = "kFolderCreationDate"
let kFolderModificationDate = "kFolderModificationDate"
let kFoldersText = "kFoldersText"
let kFoldersLongText = "kFoldersLongText"
let kFilesText = "kFilesText"
let kFilesLongText = "kFilesLongText"
let kFolderSize = "kFolderSize"
let kFolderIcons = "kFolderIcons"
let kFolderIcon = "kFolderIcon"
let kFontSettings = "kFontSettings"
let kFontColor = "kFontColor"
let kStatus = "kStatus"
let kVisible = "kVisible"
let kEnabled = "kEnabled"
let kSelected = "kSelected"
let kViewPanel = "kViewPanel"

// MARK: - Value Transformers

class PointToStringValueTransformer: ValueTransformer {
    
    override class func transformedValueClass() -> AnyClass {
        return String.self as! AnyClass
    }
    override class func allowsReverseTransformation() -> Bool {
        return true
    }
    override func transformedValue(_ value: Any?) -> Any? {
        guard let value = value as? NSPoint else { return nil }
        return NSStringFromPoint(value)
    }
    override func reverseTransformedValue(_ value: Any?) -> Any? {
        guard let value = value as? String else { return nil }
        return NSPointFromString(value)
    }
}

class BoolToVisibleStringValueTransformer: ValueTransformer {
    override class func transformedValueClass() -> AnyClass {
        return String.self as! AnyClass
    }
    override func transformedValue(_ value: Any?) -> Any? {
        guard let value = value as? Bool else { return nil }
        return value ? NSLocalizedString("Invisible", comment: "Invisible") : NSLocalizedString("Visible", comment: "Visible")
    }
}

// MARK: - Registration

struct Registration {
    static let coolFileName = "Reg.hfbin"
    static let companyFolderName = "Altomac"
    static let applicationFolderName = "com.altomac.Hide_Folders"
    static let userName = "userName"
    static let pref = "pref"
    static let maxItems = 10
    
    static func proFeatureHandler(response: NSModalResponse) {
        if response == NSAlertFirstButtonReturn {
            Link.openUrl(forTag: .altomacStore)
        }
    }

}

struct CheckPreferences {
    static let appTag = 80121537  // Hide Folder
    static let testTag = 10000000
    
    static func check(preferences: String) -> Bool {
        
        // remove dashes and blank spaces
        let preferences = preferences.replacingOccurrences(of: "-", with: "").replacingOccurrences(of: " ", with: "")
        
        // Obfuscate a fake code
        var fRC = "1"
        fRC += "2"
        fRC += "3"
        fRC += "4"
        fRC += "5"
        fRC += "6"
        fRC += "7"
        fRC += "8"
        fRC += "9"
        fRC += "0"
        fRC += "1"
        fRC += "2"
        fRC += "3"
        
        if getConvertedData(fRC, tag: appTag) {
            // cracked app
            return false
        }
        
        fRC = "0"
        fRC += "0"
        fRC += "0"
        fRC += "0"
        fRC += "1"
        fRC += "0"
        fRC += "9"
        fRC += "9"
        fRC += "9"
        fRC += "9"
        fRC += "9"
        fRC += "9"
        fRC += "9"
        
        if !getConvertedData(fRC, tag: testTag) {
            // cracked app
            return false
        }
        
        // negative and positive tests passed
        // now try to validate the registration code provided by the user
        // but avoid to accept the diagnostic code as valid
        if fRC == preferences {
            return false
        }
        
        return getConvertedData(preferences, tag: appTag)

    }
    
    static func save(prefDictionary: DataDictionary, to url: URL) -> Bool {
        
        // check data
        if let pref = prefDictionary[Registration.pref] as? String,
            check(preferences: pref) {
            
            // archive the dictionary
            let data = NSKeyedArchiver.archivedData(withRootObject: prefDictionary)
            
            do {
                try data.write(to: url, options: .atomicWrite)
                // set hidden resource
                var url = url
                var resourceValues = URLResourceValues()
                resourceValues.isHidden = true
                try url.setResourceValues(resourceValues)
                return true  // save succeeded
            } catch {
                print("can't save prefDictionary: \(error)")
                return false  // save failed
            }

        }
        
        return false
        
    }
    
    static func check(at url: URL) -> String? {
        
        do {
            let data = try Data(contentsOf: url)  // got data from URL
            if let prefDictionary = NSKeyedUnarchiver.unarchiveObject(with: data) as? DataDictionary, // got a dictionary from data
                let preferences = prefDictionary[Registration.pref] as? String, // got serial from dictionary
                check(preferences: preferences) {  // check passed
                return (prefDictionary[Registration.userName] as? String) ?? ""  // return the user name or an empty string
            }
        } catch {
//            print("can't check prefDictionary: \(error)")
        }

        return nil  // check failed
        
    }
    
    static func getConvertedData(_ data: String, tag: Int) -> Bool {
        
        if data.characters.count != 13 {
            return false
        }
        
        // given xxxxxyyyyyyyy test is positive when xxxxx xor (yyyyyyyy + xxxxx) == (tag + xxxxx)
        guard  let index = Int(data.substring(to: data.index(data.startIndex, offsetBy:5))),
            let calc = Int(data.substring(from: data.index(data.startIndex, offsetBy: 5))) else {
                return false
        }
        
        return index ^ (calc + index) == (tag + index)
        
    }

}

// MARK: - Protocols

protocol WindowControllerDelegate {
    func windowControllerWillCloseWindow(_ windowController: NSWindowController)
}
