//
//  Globals.swift
//  Hide Folders
//
//  Created by Erne on 15-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

/**
 The name of the company.
 */
let companyName = "Altomac"

/**
 The name of the app, taken from the bundle.
 */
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

/**
 The directory the application uses to store the Core Data store file.
 */
var applicationDocumentsDirectory: Foundation.URL = {
    return applicationSupportUrl.appendingPathComponent(companyName).appendingPathComponent(appName)
}()

// MARK: - Links

struct Link {
    static let kAltomacSiteUrl = "https://www.altomac.com/"
    static let kHelpUrl = "https://www.apimac.com/help/hidefolders/"
    static let kSecureOrderFormUrl = "https://www.apimac.com/store/hide_folders"
    static let kAltomacStoreUrl = "https://www.apimac.com/store/hide_folders"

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
            NSWorkspace.shared.open(url)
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
                NSWorkspace.shared.open(urls, withAppBundleIdentifier: nil, additionalEventParamDescriptor: nil, launchIdentifiers: nil)
            }
        case .reveal:
            return { urls in
                NSWorkspace.shared.activateFileViewerSelecting(urls)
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
    
    /**
     Compose the message for a failed action.
     - parameter count
     The number of items involved in the failure.
     - returns
     A formatted localized string to be used as a message for the user.
     */
    func failedMessage(count: Int) -> String {
        let countString = Pluralizable.following.countedLocalizedString(count: count)
        let itemString = Pluralizable.item.countedLocalizedString(count: count, lowercased: true)
        let couldString = Pluralizable.could.countedLocalizedString(count: count, lowercased: true)
        let actionString = countedLocalizedString(count: count, lowercased: true)
        
        let message = String.localizedStringWithFormat(NSLocalizedString("%@ %@ %@ not be %@.", comment: "<These> <items> <could> not be <action>"), countString, itemString, couldString, actionString)
        
        return message
    }

}

/**
 Enum representing useful nouns, verbs and phrases.
 */
enum Localizable: LocalizedStringConvertible {
    // MARK: Interface
    case of
    case selection
    case invisible
    case visible
    case unknown
    case count (Int)
    // MARK: Preferences
    case general
    case updates
    case registration
    // MARK: Info
    case kind
    case whereLabel
    case created
    case modified
    case enclosedItems
    case enclosedItemsDetails
    case size
    case sizeDetails
    case itemsCount (Int)
    // MARK: - Version Check
    case lastChecked
    case newVersionAvailable (version: String)
    case newVersionDescription (newVersion: String, currentVersion: String)
    case enableCheck
    case enableCheckTip
    case disableCheck
    case disableCheckTip
    // MARK: - Registration
    case register
    case registerTip
    case unregister
    case unregisterTip
    // MARK: - Password
    case enterPassword
    case reenterPassword
    case setPassword
    case passwordWindowTitle
    // MARK: - Windows
    case licenseAgreementWindowTitle
    case aboutWindowTitle
    // MARK: Features
    case passwordProtection
    case unlimitedItems
    case makeVisibleItemsAtLaunch
    case proFeature
    case unlimitedItemsInfo
    // MARK: Issue
    case issueMessage (AlertManager.Issue)
    case issueInfo (AlertManager.Issue)
    case teaser
    // MARK: Buttons
    case quitAnyway
    case cancel
    case ok
    case upgrade
    // MARK: Menus
    case actionOnSelected (action: String, selected: String, item: String)
    case showInfo
    case hideInfo
    
    /**
     The localized string for the enum
     - parameter lowercased
     If true, the string will be returned in lower case.
     */
    func localizedString(lowercased: Bool = false) -> String {
        let string: String = {
            switch self {
            // MARK: Interface
            case .of:
                return NSLocalizedString("Of", comment: "Of")
            case .selection:
                return NSLocalizedString("Selection", comment: "Selection")
            case .invisible:
                return NSLocalizedString("Invisible", comment: "Invisible")
            case .visible:
                return NSLocalizedString("Visible", comment: "Visible")
            case .unknown:
                return NSLocalizedString("Unknown", comment: "Unknown")
            case let .count(count):
                return String.localizedStringWithFormat("%d count(s)", count)
            // MARK: Preferences
            case .general:
                return NSLocalizedString("General", comment: "General")
            case .updates:
                return NSLocalizedString("Updates", comment: "Updates")
            case .registration:
                return NSLocalizedString("Registration", comment: "Registration")
            // MARK: Info
            case .kind:
                return NSLocalizedString("Kind:", comment: "Kind Label")
            case .whereLabel:
                return NSLocalizedString("Where:", comment: "Where Label")
            case .created:
                return NSLocalizedString("Created:", comment: "Created Label")
            case .modified:
                return NSLocalizedString("Modified:", comment: "Modified Label")
            case .enclosedItems:
                return NSLocalizedString("Enclosed Items:", comment: "Enclosed Items Label")
            case .enclosedItemsDetails:
                return NSLocalizedString("including nested", comment: "Enclosed Items details")
            case .size:
                return NSLocalizedString("Size:", comment: "Enclosed Items Label")
            case .sizeDetails:
                return NSLocalizedString("on disk", comment: "Size details")
            case let .itemsCount(count):
                let countString = Localizable.count(count).localizedString()
                let itemString = Pluralizable.item.countedLocalizedString(count: count, lowercased: true)
                return "\(countString) \(itemString)"
            // MARK: - Version Check
            case .lastChecked:
                return NSLocalizedString("Last checked", comment: "Last checked")
            case let .newVersionAvailable(version):
                return String.localizedStringWithFormat(NSLocalizedString("New version %@ available.", tableName: "Registration", comment: "New version available"), version)
            case let .newVersionDescription(newVersion, currentVersion):
                return String.localizedStringWithFormat(NSLocalizedString("New version is %@, you have %@.", tableName: "Registration", comment: "New version description"), newVersion, currentVersion)
            case .enableCheck:
                return NSLocalizedString("Enable Checking", tableName: "Registration", comment: "Enable Version Checking")
            case .enableCheckTip:
                return NSLocalizedString("Enable automatic check for updates", tableName: "Registration", comment: "Enable automatic check tooltip")
            case .disableCheck:
                return NSLocalizedString("Disable Checking", tableName: "Registration", comment: "Disable Version Checking")
            case .disableCheckTip:
                return NSLocalizedString("Disable automatic check for updates", tableName: "Registration", comment: "Disable automatic check tooltip")
                // MARK: - Registration
            case .register:
                return NSLocalizedString("Register", tableName: "Registration", comment: "Register")
            case .registerTip:
                return NSLocalizedString("Register the application", tableName: "Registration", comment: "Register the application")
            case .unregister:
                return NSLocalizedString("Unregister This Copy", tableName: "Registration", comment: "Unregister This Copy")
            case .unregisterTip:
                return NSLocalizedString("Remove the registration license", tableName: "Registration", comment: "Remove the registration license")
            // MARK: - Password
            case .enterPassword:
                return NSLocalizedString("Please enter the password:", comment: "Enter Password Caption")
            case .reenterPassword:
                return NSLocalizedString("Please re-enter the password:", comment: "Re-enter Password Caption")
            case .setPassword:
                return NSLocalizedString("Please enter the new password:", comment: "Enter New Password Caption")
            // MARK: - Windows
            case .passwordWindowTitle:
                return NSLocalizedString("Hide Folders Password", comment: "Password Window Title")
            case .licenseAgreementWindowTitle:
                return NSLocalizedString("License Agreement", comment:"License Agreement Window Title")
            case .aboutWindowTitle:
                return NSLocalizedString("About Hide Folders", comment: "About Window Title")
            // MARK: Features
            case .passwordProtection:
                return NSLocalizedString("Password Protection", tableName: "Registration", comment: "Password Protection")
            case .unlimitedItems:
                return NSLocalizedString("Hide an Unlimited Number of Items", tableName: "Registration", comment: "Hide an Unlimited Number of Items")
            case .makeVisibleItemsAtLaunch:
                return NSLocalizedString("Make Visible All Items At Launch", tableName: "Registration", comment: "Make Visible All Items At Launch")
            case .proFeature:
                return String.localizedStringWithFormat(NSLocalizedString("This feature is available in %@ Pro. To purchase it or to learn more, click on the “Upgrade” button.", tableName: "Registration", comment: "Add this feature message"), appName)
            case .unlimitedItemsInfo:
                return String.localizedStringWithFormat(NSLocalizedString("With the standard version of %@ you can add up to 10 items at a time. You can remove this limitation by upgrading to %@ Pro.", tableName: "Registration", comment: "Hide an Unlimited Number of Items feature message"), appName, appName)
            // MARK: Issue
            case let .issueMessage(issue):
                switch issue {
                case let .error(error):
                    return error.localizedDescription
                case .commitError:
                    return NSLocalizedString("Unable to commit changes.", comment: "Unable to commit changes")
                case .saveError:
                    return NSLocalizedString("Could not save changes while quitting. Quit anyway?", comment: "Quit without saves error question message")
                case .incorrectPassword:
                    return NSLocalizedString("Sorry, the password you entered is incorrect.", comment: "Incorrect password")
                case .invalidCode:
                    return NSLocalizedString("Registration code is invalid.", tableName: "Registration", comment: "Invalid code")
                case let .removingUnresolvedHidden(objects):
                    let count = objects.count
                    let countString = Pluralizable.following.countedLocalizedString(count: count)
                    let itemString = Pluralizable.item.countedLocalizedString(count: count, lowercased: true)
                    let isHiddenString = "\(Pluralizable.isVerb.countedLocalizedString(count: count, lowercased: true)) \(Action.hide.countedLocalizedString(count: count, lowercased: true))"
                    let availableString = Pluralizable.available.countedLocalizedString(count: count, lowercased: true)
                    let removeItString = Pluralizable.removeIt.countedLocalizedString(count: count, lowercased: true)
                    
                    return String.localizedStringWithFormat(NSLocalizedString("%@ %@ %@ but not currently %@. %@ anyway?", comment: "<These> <items> <isHidden> but not <available>. <remove it> anyway?"), countString, itemString, isHiddenString, availableString, removeItString)
                case .removingHidden:
                    return NSLocalizedString("Hidden items can't be removed.", comment: "Removing hidden")
                case let .proFeature(feature):
                    return feature.message
                }
            case let .issueInfo(issue):
                switch issue {
                case let .error(error):
                    return error.localizedFailureReason ?? ""
                case .commitError:
                    return NSLocalizedString("Quit canceled, try again later.", comment: "Quit canceled")
                case .saveError:
                    return NSLocalizedString("Quitting now will lose any changes you have made since the last successful save.", comment: "Quit without saves error question info");
                case .incorrectPassword:
                    return NSLocalizedString("The application will now quit.", comment: "Incorrect password info")
                case .invalidCode:
                    return NSLocalizedString("Check that it is typed exactly as the one that was sent to you in the registration confirmation email.", tableName: "Registration", comment: "Check code typing")
                case let .removingUnresolvedHidden(objects):
                    return AlertManager.composeDescription(with: objects.map { SecretFolder.ItemError.unresolvedHiddenGuard(itemName: $0.name, volumeName: $0.availableVolumeName) },
                    helpTeaser: true)
                case .removingHidden:
                    return NSLocalizedString("Make them visible and try again.", comment: "Removing hidden info")
                case let .proFeature(feature):
                    return feature.info
                }
            case .teaser:
                return NSLocalizedString("If you need support, please click on the question mark button.", comment: "Support teaser")
            // MARK: Buttons
            case .quitAnyway:
                return NSLocalizedString("Quit Anyway", comment: "Quit anyway button")
            case .cancel:
                return NSLocalizedString("Cancel", comment: "Cancel Button")
            case .ok:
                return NSLocalizedString("OK", comment: "OK Button")
            case .upgrade:
                return NSLocalizedString("Upgrade", tableName: "Registration", comment: "Upgrade Button")
            // MARK: Menus
            case let .actionOnSelected(action, selected, item):
                return String.localizedStringWithFormat(NSLocalizedString("%1$@ %2$@ %3$@", comment: "<Action> <Selected> <Items>"), action, selected, item)
            case .showInfo:
                return NSLocalizedString("Show Info", comment: "Show Info")
            case .hideInfo:
                return NSLocalizedString("Hide Info", comment: "Hide Info")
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
    case visible
    case invisible
    case removeIt
    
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
            case .visible:
                return (format: "%d Visible(s)", comment: "Visible(s)")
            case .invisible:
                return (format: "%d Invisible(s)", comment: "Invisible(s)")
            case .removeIt:
                return (format: "%d RemoveIt(s)", comment: "RemoveIt(s)")
            }
        }()
        
        let string = String.localizedStringWithFormat(NSLocalizedString(localized.format, comment: localized.comment), count)
        return lowercased ? string.lowercased() : string
    }
}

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

/**
 Convert a point to a string representation.
 */
class PointToStringValueTransformer: ValueTransformer {
    
    override class func transformedValueClass() -> AnyClass {
        return NSString.self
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

/**
 Convert a bool to a string representing the invisible state for true and visible for false.
 */
class BoolToVisibleStringValueTransformer: ValueTransformer {
    override class func transformedValueClass() -> AnyClass {
        return NSString.self
    }
    override func transformedValue(_ value: Any?) -> Any? {
        guard let value = value as? Bool else { return nil }
        return value ? Localizable.invisible.localizedString() : Localizable.visible.localizedString()
    }
}

/**
 Convert a NSValue to a point.
 */
class ValueToPointTransformer: ValueTransformer {
    
    override class func transformedValueClass() -> AnyClass {
        return NSValue.self
    }
    override class func allowsReverseTransformation() -> Bool {
        return true
    }
    override func transformedValue(_ value: Any?) -> Any? {
        guard let value = value as? NSValue else { return nil }
        if #available(macOS 10.13, *) {
            return try? NSKeyedArchiver.archivedData(withRootObject: value,
                                                     requiringSecureCoding: true)
        } else {
            return NSKeyedArchiver.archivedData(withRootObject: value)
        }
    }
    override func reverseTransformedValue(_ value: Any?) -> Any? {
        guard let value = value as? Data else { return nil }
        if #available(macOS 10.13, *) {
            return try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSValue.self,
                                                           from: value)
        } else {
            return try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(value)
        }
    }
}

/**
 Convert a NSValue to a sictionary.
 */
class DataToDictionaryTransformer: ValueTransformer {
    
    override class func transformedValueClass() -> AnyClass {
        return NSDictionary.self
    }
    override class func allowsReverseTransformation() -> Bool {
        return true
    }
    override func transformedValue(_ value: Any?) -> Any? {
        guard let value = value as? NSDictionary else { return nil }
        if #available(macOS 10.13, *) {
            return try? NSKeyedArchiver.archivedData(withRootObject: value,
                                                     requiringSecureCoding: true)
        } else {
            return NSKeyedArchiver.archivedData(withRootObject: value)
        }
    }
    override func reverseTransformedValue(_ value: Any?) -> Any? {
        guard let value = value as? Data else { return nil }
        if #available(macOS 10.13, *) {
            let classes = [NSString.self,
                           NSNumber.self,
                           NSDictionary.self,
                           NSDate.self,
                           NSImage.self,
                           NSURL.self]
                              
            return try? NSKeyedUnarchiver.unarchivedObject(ofClasses: classes,
                                                           from: value)
        } else {
            return try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(value)
        }
    }
}

// MARK: - Registration

/**
 Manages some app registration constants and minor tasks.
 */
struct Registration {
    static let coolFileName = "Reg.hfbin"
    static let paddleFileName = "paddata.padl"
    static let companyFolderName = "Altomac"
    static let applicationFolderName = "com.altomac.Hide_Folders"
    static let userName = "userName"
    static let pref = "pref"
    static let maxItems = 10
    static let defaultPrefs: String = {
        let a = [010,
                 018,
                 012,
                 1178]
        let formatter = NumberFormatter()
        formatter.paddingCharacter = "0"
        formatter.formatWidth = 3
        return a.enumerated().map({ (index: Int, element: Int) -> String in
            if index == 3 {
                formatter.formatWidth = 4
            }
            return formatter.string(from: NSNumber(value: element)) ?? ""
        }).joined(separator: "-")
    }()

    /**
     Standard handler for pro feature alert.
     */
    static func proFeatureHandler(response: NSApplication.ModalResponse) {
        if response == .alertFirstButtonReturn {
            #if USE_PADDLE
            self.appDelegate.buyWithWindow(self.view.window)
            #else
            Link.openUrl(forTag: .altomacStore)
            #endif
        }
    }

}

/**
 Handle registration tasks.
 */
struct CheckPreferences {
    static let appTag = 80121537  // Hide Folder
    static let testTag = 10000000
    
    /**
     Validate a serial string
     */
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
    
    /**
     Check and save serial to a file.
     */
    static func save(prefDictionary: DataDictionary, to url: URL) -> Bool {
        
        // check data
        if let pref = prefDictionary[Registration.pref] as? String,
            check(preferences: pref) {
            
//            // archive the dictionary
//            if let data = {
//                if #available(macOS 10.13, *) {
//                    return try? NSKeyedArchiver.archivedData(withRootObject: prefDictionary,
//                                                             requiringSecureCoding: true)
//                } else {
//                    return NSKeyedArchiver.archivedData(withRootObject: prefDictionary)
//                }
//                //            NSKeyedArchiver.archivedData(withRootObject: prefDictionary)
//            }() {
//
//            }

            do {
                // archive the dictionary
                let data = try {
                    if #available(macOS 10.13, *) {
                        return try NSKeyedArchiver.archivedData(withRootObject: prefDictionary,
                                                                 requiringSecureCoding: true)
                    } else {
                        return NSKeyedArchiver.archivedData(withRootObject: prefDictionary)
                    }
                    //            NSKeyedArchiver.archivedData(withRootObject: prefDictionary)
                }()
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
    
    /**
     Retrieve serial file from URL and validate it.
     - returns 
     The user name on success or nil on fail.
     */
    static func check(at url: URL) -> String? {
        
        do {
            let data = try Data(contentsOf: url)  // got data from URL
            if let prefDictionary = try {
                if #available(macOS 10.13, *) {
                    return try NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSDictionary.self,
                                                                              NSString.self],
                                                                  from: data) as? DataDictionary
                } else {
                    return try NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(data) as? DataDictionary
                }
            }(),
            //            if let prefDictionary = NSKeyedUnarchiver.unarchiveObject(with: data) as? DataDictionary, // got a dictionary from data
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
        
        if data.count != 13 {
            return false
        }
        
        // given xxxxxyyyyyyyy test is positive when xxxxx xor (yyyyyyyy + xxxxx) == (tag + xxxxx)
        guard let index = Int(data[..<data.index(data.startIndex, offsetBy:5)]),
            let calc = Int(data[data.index(data.startIndex, offsetBy:5)...]) else {
                return false
        }
        
        return index ^ (calc + index) == (tag + index)
        
    }

}

// MARK: - Protocols

/**
 Protocol for a window controller delegate
 */
protocol WindowControllerDelegate {
    /**
     Notify the delegate that the controller's window is about to close.
     */
    func windowControllerWillCloseWindow(_ windowController: NSWindowController)
}

protocol DimmableViewHolder {
    var imageView: NSImageView? { get }
    /**
     Set the appropriate alpha value for the view.
     - parameter dimmed
     The hidden state of the represented Hide Folder object.
     - parameter animate
     Animate the alpha setting if true.
     */
    func updateViewAlpha(_ dimmed: Bool, animate: Bool)
}

extension DimmableViewHolder {
    func updateViewAlpha(_ dimmed: Bool, animate: Bool = false) {
        // make sure we got an image view
        guard let imageView = imageView else { return }
        // compute appropriate alpha
        let alphaValue = dimmed ? SecretFolder.invisibleAlpha : 1.0
        // make sure to avoid unnecessary work 
        guard imageView.alphaValue != alphaValue else { return }
        
        if animate {
            imageView.animator().alphaValue = alphaValue
        } else {
            imageView.alphaValue = alphaValue
        }
    }
}


