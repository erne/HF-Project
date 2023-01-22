//
//  ListViewManager.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 14-05-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

/**
 The data source requirements for our List View manager.
 */
protocol ListViewManagerDataSource {
    // cannot use DraggableClass as Set<AnyHashable> is not friendly with protocols
    var objects: [HideFolder] { get }
}

/**
 A manager for our List View subclass, relieves much of the burden usually laid upon view controllers.
 */
class ListViewManager: NSObject {
    /**
     enum representing the size at which the item icon should be displayed, two sizes are currently supported:
     
     small
     
     large
     
     */
    enum IconSize: Int {
        case small
        case large
        
        var height: CGFloat {
            switch self {
            case .small:
                return 25.0
            case .large:
                return 45.0
            }
        }
    }
    
    /**
     Keep our preference keys handy in this structure.
     */
    struct Key {
        static let listSortDescriptors = "ListSortDescriptors"
        static let listIconSize = "ListIconSize"
        static let listTextSize = "ListTextSize"
        static let listAlternateColorRows = "listAlternateColorRows"
    }
    
    /**
     A name space for useful identifiers
     */
    struct Identifier {
        // the table View invisible buttons row identifier
        static let invisibleButtonsRow = InvisibleButtonsTableRowView.Identifier.row
        // the table View invisible buttons row identifier
        static let sizableTextTableRowView = SizableTextTableRowView.Identifier.row
    }
    
    /**
     The Table View we're entitled to manage.
     */
    let tableView: TableView
    
    /**
     The data source providing our content.
     */
    let dataSource: ListViewManagerDataSource
    
    init(tableView: TableView, dataSource: ListViewManagerDataSource) {
        self.tableView = tableView
        self.dataSource = dataSource
    }
    
    // MARK: - public vars
    
    /**
     The sort order for our Table View.
     */
    @objc dynamic var sortDescriptors = [NSSortDescriptor(key: SecretFolder.Key.name, ascending: true, selector: #selector(NSString.localizedCaseInsensitiveCompare(_:)))] {
        didSet {
            (tableView.delegate as? TableViewDelegate)?.tableView(tableView, willChangeSortDescriptors: sortDescriptors)
        }
    }
    
    let useInvisibleButtonsTableRow = true
    
    /**
     The custom row for our Table View is a subclass of InvisibleButtonsTableRowView.
     */
    var rowView: NSTableRowView {
        // implementation trying to use recommended tableView.makeView method, but it always fails for row views.
        let rowView = (useInvisibleButtonsTableRow ?
                       tableView.makeView(withIdentifier: Identifier.invisibleButtonsRow, owner: self) as? InvisibleButtonsTableRowView ??
                       {let rowView = InvisibleButtonsTableRowView(); rowView.identifier = Identifier.invisibleButtonsRow; return rowView}() :
                        tableView.makeView(withIdentifier: Identifier.sizableTextTableRowView, owner: self) as? SizableTextTableRowView ??
                       {let rowView = SizableTextTableRowView(); rowView.identifier = Identifier.sizableTextTableRowView; return rowView}())
        rowView.textSize = textSize
        return rowView
    }

    /**
     Size of item label text font.
     */
    var textSize = NSFont.systemFontSize {
        didSet {
            tableView.reloadData()
        }
    }
    
    /**
     Convenience var for binding to an indexed representation of size values.
     */
    @objc var textSizeIndex: UInt {
        get {
            // make sure to never go below zero
            return UInt(max(Int(textSize) - 10, 0))
        }
        set {
            // this implies text size will never be set lower than 10 here
            textSize = CGFloat(newValue + 10)
        }
    }

    /**
     The size at which we want to display the icons of our list items.
     */
    var iconSize = IconSize.small {
        didSet {
            tableView.rowHeight = iconSize.height
        }
    }
    
    /**
     Whether we want to use alternating colors for the list rows.
     */
    @objc var alternateColorRows = false {
        didSet {
            tableView.usesAlternatingRowBackgroundColors = alternateColorRows
            tableView.needsDisplay = true
        }
    }
    
    // MARK: - public methods

    /**
     Set up the Table View with preference settings.
     */
    func loadPrefs() {
        // register user defaults
        let defaults = [Key.listIconSize: 1,
                        Key.listTextSize: NSFont.systemFontSize,
                        Key.listAlternateColorRows: false] as [String : Any]

        let userDefaults = UserDefaults.standard
        userDefaults.register(defaults: defaults)
        
        if let data = userDefaults.data(forKey: Key.listSortDescriptors),
           let sortDescriptors = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSArray.self, NSSortDescriptor.self],
                                                                         from: data) as? [NSSortDescriptor] {
//            unarchiveObject(with: data) as? [NSSortDescriptor] {
            sortDescriptors.forEach { $0.allowEvaluation() } 
            self.sortDescriptors = sortDescriptors
        }
        
        let iconSize = userDefaults.integer(forKey: Key.listIconSize)
        self.iconSize = (IconSize(rawValue: iconSize)) ?? .large  // in theory enum initializer can fail, make sure to have valid value
        
        let textSize = userDefaults.integer(forKey: Key.listTextSize)
        self.textSize = CGFloat(textSize) 
        
        alternateColorRows = userDefaults.bool(forKey: Key.listAlternateColorRows)
    }
    
    /**
     Save the Table View settings to preferences.
     */
    func savePrefs() {
        let userDefaults = UserDefaults.standard
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: sortDescriptors, requiringSecureCoding: true) {
            userDefaults.set(data,
                             forKey: Key.listSortDescriptors)
        }
                         
//                         archivedData(withRootObject: sortDescriptors), forKey: Key.listSortDescriptors)
        userDefaults.set(iconSize.rawValue, forKey: Key.listIconSize)
        userDefaults.set(Int(textSize), forKey: Key.listTextSize)
        userDefaults.set(alternateColorRows, forKey: Key.listAlternateColorRows)
    }

}
