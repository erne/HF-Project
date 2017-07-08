//
//  VersionCheck.swift
//  Hide Folders
//
//  Created by Erne on 28-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

/**
 A protocol for the VersionCheckDelegate object.
 */
protocol VersionCheckDelegate: AnyObject {
    /**
     A notification sent to the delegate when a version check has been performed. The notification object is the kVersionCheck and the notification userInfo is the versionDictionary.
     */
    func versionCheckCompleteNotification(_ notification: Notification)

}

enum VersionCheckErrorCode: Int {
    case noUpdates = 0  // no updates found
    case noUpdateData = -1  // no update data found
    case noLocaleData = -2   // no locale data found
    case noData = -3   // no data found
}

class VersionCheckError: NSError {
    
    struct Code {
        static let  noUpdates = 0  // no updates found
        static let  noUpdateData = -1  // no update data found
        static let  noLocaleData = -2   // no locale data found
        static let  noData = -3   // no data found
    }
    
    static let versionCheckErrorDomain = "VersionCheckErrorDomain"
    
    override var localizedDescription: String {
        if domain == VersionCheckError.versionCheckErrorDomain {
            return NSLocalizedString("Version check failed.", tableName: "Registration", comment: "Version check failed.")
        }
        return super.localizedDescription
    }
    
    override var localizedFailureReason: String? {
        if let reason = super.localizedFailureReason {
            return reason
        } else if let underlyingError = userInfo[NSUnderlyingErrorKey] as? NSError,
            let reason = underlyingError.localizedFailureReason {
            return reason
        }
        // fallback
        return NSLocalizedString("Try again later.", tableName: "Registration", comment: "Try again later.")
    }
    
    override var localizedRecoverySuggestion: String? {
        if let suggestion = super.localizedRecoverySuggestion {
            return suggestion
        }
        return NSString(format: NSLocalizedString("Please check if there is an update for %@ in the download page of our website.", tableName: "Registration", comment: "Please check download page") as NSString, appName) as String
    }
    
    override var localizedRecoveryOptions: [String]? {
        if let options = super.localizedRecoveryOptions {
            return options
        }
        if code != Code.noUpdates {
            return [NSLocalizedString("Go to Download Page", tableName: "Registration", comment: "Go to Download Page"),
                    NSLocalizedString("Cancel", comment: "Cancel")]
        }
        return nil
    }

}


///*!
// The name identifying a version check notification. The notification object is the kVersionCheck and the notification userInfo is the versionDictionary.
// */
//let kVersionCheckNotification = "VersionCheckNotification"
///*!
// The key for the last version data in the version dictionary.
// */
//let kVersionCheckLastVersionKey = "LastVersion"
///*!
// The key for the download URL data in the version dictionary.
// */
//let kVersionCheckDownloadURLKey = "DownloadUrl"
///*!
// The key for the title data in the version dictionary.
// */
//let kVersionCheckTitleTextKey = "TitleText"
///*!
// The key for the info data in the version dictionary.
// */
//let kVersionCheckInfoTextKey = "InfoText"
///*!
// The key for the error data in the version dictionary.
// */
//let kVersionCheckErrorKey = "Error"

class VersionCheck {

    struct Parser {
        static let englishLanguage = Locale(identifier: "en").localizedString(forIdentifier: "en") ?? "English"
        // build a default error description
        static let localizedDescription = NSLocalizedString("Version check failed.", tableName: "Registration", comment: "Version check failed")
        
        static var language: String = {
            let localeIdentifier = Locale.canonicalIdentifier(from: Bundle.main.preferredLocalizations.first ?? "en")
            return Locale(identifier: "en").localizedString(forIdentifier: localeIdentifier) ?? englishLanguage
        }()
        
        static func appVersionString(_ versionString: String) -> String? {
            if let localizedVersionString = localizedVersionString(versionString, forLanguage: language) {
                
                return localizedVersionString
                
            } else if language != englishLanguage {
                return localizedVersionString(versionString, forLanguage: englishLanguage)
            }
            
            return nil
            
        }
        
        static func errorWithFailureReason(_ reason: String) -> VersionCheckError {
            return VersionCheckError(domain: VersionCheckError.versionCheckErrorDomain,
                                     code: VersionCheckError.Code.noLocaleData,
                                     userInfo: [NSLocalizedDescriptionKey: localizedDescription,
                                                NSLocalizedFailureReasonErrorKey: reason])
        }
        
        static var noLocaleDataError: VersionCheckError {
            // build the failure reason string
            let localizedFailureReason = String(format: NSLocalizedString("Localized data for %@ not found.", tableName: "Registration", comment: "Localized data for locale not found"), language)
            return errorWithFailureReason(localizedFailureReason)
        }
        
        static var incorrectRegexError: VersionCheckError {
            // build the failure reason string
            let localizedFailureReason = NSLocalizedString("Incorrect regex.", tableName: "Registration", comment: "Incorrect regex")
            return errorWithFailureReason(localizedFailureReason)
        }

        static func parse(versionString: String) throws -> [String: String] {
            
            guard let appVersionString = appVersionString(versionString) else { throw noLocaleDataError }
            
            // create a range representing all our localized version data
            let range = NSRange(location: 0, length: appVersionString.characters.count)
            
            // fill an array with the version data tags
            let versionKeys = [Key.latestVersion, Key.downloadUrl, Key.titleText, Key.infoText];
            
            // build a regex pattern to retrieve the data we're interested in
            let pattern = String(format: "<%@>(.*)</%@>|<%@>(.*)</%@>|<%@>(.*)</%@>|<%@>(.*)</%@>",
                                 versionKeys[0], versionKeys[0],
                                 versionKeys[1], versionKeys[1],
                                 versionKeys[2], versionKeys[2],
                                 versionKeys[3], versionKeys[3])
            
            // build a regex
            do {
                let regex = try NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators, .anchorsMatchLines])
                
                // init a dictionary to be used inside the code block
                var versionDictionary = [String: String]()
                
                // enumerate all the regex matches
                regex.enumerateMatches(in: appVersionString,
                                       options: [],
                                       range: range,
                                       using: { (result, flags, stop) in
                                        guard let result = result else { return }
                                        // iterate the result ranges, skipping the first which holds the whole found string
                                        for i in 1..<result.numberOfRanges {
                                            if result.rangeAt(i).location != NSNotFound {
                                                // the range at this index holds a valid value, store it in the results dictionary using the appropriate key
                                                versionDictionary[versionKeys[i - 1]] = appVersionString.substring(with: result.rangeAt(i))
                                                // bail out here since the remaining ranges don't hold valid values
                                                break
                                            }
                                        }
                                        
                })
                
                if versionDictionary.count == 0 {
                    // cannot find proper data
                    let localizedFailureReason = NSLocalizedString("No data found.", tableName: "Registration", comment: "No data found")
                    throw errorWithFailureReason(localizedFailureReason)
                }
                
                return versionDictionary
                
                
            } catch {
                // the regex pattern was malformed, bail out
                throw incorrectRegexError
            }
            
        }
        
        static func parse(versionData: Data) throws -> [String: String] {
            if let versionString = String(data:versionData, encoding: .utf8) {
                return try parse(versionString: versionString)
            }
            // cannot find proper data
            let localizedFailureReason = NSLocalizedString("Data not convertible to string.", tableName: "Registration", comment: "Data not convertible to string")
            throw errorWithFailureReason(localizedFailureReason)
            
        }
        
        
        static func localizedVersionString(_ versionString: String, forLanguage language: String) -> String? {
            do {
                // build a regex pattern to find version data in the required language
                let pattern = String(format: "^<%@>(.*)^</%@>", language, language)
                
                // build a regex
                let regex = try NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators, .anchorsMatchLines])
                
                // get the localized version data
                if let match = regex.firstMatch(in: versionString, options: [], range: versionString.nsRange(from: versionString.range)),
                    match.numberOfRanges > 1 {
                    // get the localized version data pertaining to our app into a string
                    return versionString.substring(with: match.rangeAt(1))
                }

            } catch {
                // the regex pattern was incorrect, bail out
                return nil
            }
            
            return nil
        }
        
    }
    
    /**
     The name identifying a version check notification. The notification object is the kVersionCheck and the notification userInfo is the versionDictionary.
     */
    static let notification = Notification.Name("VersionCheckNotification")
    struct Key {
        /**
         The key for the last version version check date.
         */
        static let lastUpdatesCheck = "LastUpdatesCheck"
        /**
         The key for the last version data in the version dictionary.
         */
        static let latestVersion = "LastVersion"
        /**
         The key for the download URL data in the version dictionary.
         */
        static let downloadUrl = "DownloadUrl"
        /**
         The key for the title data in the version dictionary.
         */
        static let titleText = "TitleText"
        /**
         The key for the info data in the version dictionary.
         */
        static let infoText = "InfoText"
        /**
         The key for the error data in the version dictionary.
         */
        static let error = "Error"
    }
    
    weak var delegate: VersionCheckDelegate?
    
    var versionDictionary = [String: Any]()
       
    public func checkVersion() {
        
        // the URL where versions file resides
        guard let versionUrl = URL(string: "https://www.apimac.com/version_checking/HideFolders.xml") else { return }
        
        let urlRequest = URLRequest(url: versionUrl, cachePolicy: .reloadIgnoringCacheData, timeoutInterval: 5)
        let dataTask = URLSession.shared.dataTask(with: urlRequest) { (data, response, error) in
            if let error = error as NSError? {
                // no versions string, stuff the error into the dictionary
                print("Error retrieving versions data: \(error.localizedDescription)")
                // an instance of our custom error class
                
                self.versionDictionary = [Key.error: VersionCheckError(domain: error.domain, code: error.code, userInfo: error.userInfo)]
            } else {
                
                if let data = data,
                    let versionString = String(data: data, encoding: .utf8) {
                    
                    do {
                        self.versionDictionary = try Parser.parse(versionString: versionString)
                        // parsing succeeded, get latest app version found in the versions file
                        if let lastAppVersionString = self.versionDictionary[Key.latestVersion] as? String,
                            // get the current app version
                            let appVersionString = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
                            
                            // set the current date as the last update check date into the user defaults
                            UserDefaults.standard.set(Date(), forKey: Key.lastUpdatesCheck)
                            
                            
                            if lastAppVersionString.compare(appVersionString, options: .numeric) == .orderedDescending {
                                // our app has got an update, tell it to the world
                                self.updateAvailable()
                            } else {
                                // our app is up to date
                                // pass a meaningful error to the dictionary
                                let tag = "\(appName) \(appVersionString)"
                                let localizedDescription = NSLocalizedString("You're up-to-date.", tableName: "Registration",comment: "You're up-to-date")
                                let localizedFailureReason = NSLocalizedString("Application is up to date.", tableName: "Registration", comment: "Application is up to date")
                                let localizedRecoverySuggestion = NSString(format: NSLocalizedString("%@ is currently the newest version available.", tableName: "Registration", comment: "This is currently the newest version available") as NSString, tag)
                                let errorDictionary = [NSLocalizedDescriptionKey: localizedDescription,
                                                       NSLocalizedFailureReasonErrorKey: localizedFailureReason,
                                                       NSLocalizedRecoverySuggestionErrorKey: localizedRecoverySuggestion] as [String : Any]
                                let error = VersionCheckError(domain: VersionCheckError.versionCheckErrorDomain,
                                                              code: VersionCheckError.Code.noUpdates,
                                                              userInfo: errorDictionary)
                                self.versionDictionary = [Key.error: error]
                            }
                        }
                        
                    } catch {
                        self.versionDictionary = [Key.error: error]
                    }
                    
                }
            }
            
            // notify that a version check has been perfomed
            let notification = Notification(name: VersionCheck.notification, object: self, userInfo: self.versionDictionary)
            NotificationCenter.default.post(notification)
            self.delegate?.versionCheckCompleteNotification(notification)
            
        }

        dataTask.resume()
        
    }
    
    func updateAvailable() {
        // leave it to subclasses
    }
    
}
