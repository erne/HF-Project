//
//  ViewOptionsController.swift
//  Hide Folders
//
//  Created by Erne on 03-05-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 A controller for the view options.
 */
class ViewOptionsController: NSTabViewController {
    
    /**
     Name space for View options identifiers.
     */
    struct ViewOptionsIdentifier {
        static let collection = "CollectionViewOptionsTab"
        static let list = "ListViewOptionsTab"
    }
    
    /**
     Useful keys for observations.
     */
    struct Key {
        static let selectedTabViewItemIndex = "selectedTabViewItemIndex"
    }

    /** 
     flag to keep track of set up, which could be performed at different stages whether instantiated as popover segue or window controller.
     */
    var setupComplete = false
    
    /**
     Keep handy the view controller we represent.
     */
    var viewController: ViewController {
        return representedObject as! ViewController
    }
    
    /**
     Keep track of the pane sizes as set in the nib.
     */
    var originalSize = [String: NSSize]()
    
    
    
    var tabItemIndexChangedContext = 0
    
    override var representedObject: Any? {
        didSet {
            if !isViewLoaded { return }
            
            setup()
        }
    }
    
    func setup() {
        // make sure our represented object is already set
        guard let _ = representedObject else { return }
        
        for tabViewItem in tabViewItems {
            switch tabViewItem.identifier as! String {
            case ViewOptionsIdentifier.collection:
                tabViewItem.viewController?.representedObject = viewController.collectionViewController.collectionViewManager
            case ViewOptionsIdentifier.list:
                tabViewItem.viewController?.representedObject = viewController.listViewController.listViewManager
            default:
                break
            }
        }
        // observe tab item change in the view controller to display the appropriate options pane.
        selectedTabViewItemIndex = viewController.selectedTabViewItemIndex
        // remove observation since popover will disappear anyway
//        viewController.addObserver(self, forKeyPath: Key.selectedTabViewItemIndex, options: .new, context: &tabItemIndexChangedContext)
        
        // flag set up complete
        setupComplete = true
    }

    override func viewDidLoad() {
        // Do view setup here.
        for tabViewItem in tabViewItems {
            if let identifier = tabViewItem.identifier as? String,
                let size = tabViewItem.viewController?.view.frame.size {
                originalSize[identifier] = size
            }
        }
        // call super
        super.viewDidLoad()
        // finish setup
        if !setupComplete {
            setup()
        }
    }
    
    deinit {
        // remove observation of tab item change in the view controller
//        viewController.removeObserver(self, forKeyPath: Key.selectedTabViewItemIndex)
    }
    
    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        
        // animate the tab change
        if let window = view.window,
            let identifier = tabViewItem?.identifier as? String,
            let size = originalSize[identifier] {
            let contentFrame = window.frameRect(forContentRect: NSRect(origin: CGPoint(x: 0,y: 0), size: size))
            var frame = window.frame
            if window.isVisible {
                frame.origin.y += frame.height - contentFrame.height
            }
            frame.size = contentFrame.size
            window.setFrame(frame, display: true, animate: true)
        }
        
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if context == &tabItemIndexChangedContext,
            let index = change?[.newKey] as? Int {
            // select the appropriate options pane
            selectedTabViewItemIndex = index
        }
    }
    
}

/**
 The controller of collection view options.
 */
class IconsViewOptionsController: NSViewController {
    
    /**
     Namespace for sort keys.
     */
    struct OrderKey {
        static let name = "name"
        static let hidden = "hidden"
    }
    
    @IBOutlet weak var layoutStyleMenu: NSPopUpButton!
    
    @IBOutlet weak var iconSizeSlider: NSSlider!
    
    @IBOutlet weak var backgroundOptionsTabView: NSTabView!
    
    @IBOutlet weak var backgroundOptionsBox: BackgroundStyleOptionsBox!
    
    @IBOutlet weak var backgroundColorWell: NSColorWell!
    
    @IBOutlet weak var backgroundImageView: NSImageView!
   
    /**
     Keep handy the collection view manager, which we represent.
     */
    var collectionViewManager: CollectionViewManager {
        return representedObject as! CollectionViewManager
    }
    
    override var representedObject: Any? {
        didSet {
            // layout style menu
            let tag: Int = {
                switch collectionViewManager.layoutStyle {
                case .grid:
                    return 1
                case let .ordered(key) where key != nil:
                    switch key! {
                    case OrderKey.hidden:
                        return 3
                    default:
                        // defaults to name
                        return 2
                    }
                default:  // free
                    return 0
                }
            }()
            layoutStyleMenu.selectItem(withTag: tag)
            
            // background radio
            if let backgroundOptionRadio = backgroundOptionsBox.backgroundOptionRadio[collectionViewManager.backgroundStyle] {
                backgroundOptionRadio.state = .on
                backgroundOptionsTabView.selectTabViewItem(at: backgroundOptionRadio.tag)
            } else if collectionViewManager.backgroundStyle == .colorImage,
                let colorRadioButton = backgroundOptionsBox.backgroundOptionRadio[.color],
                let imageRadioButton = backgroundOptionsBox.backgroundOptionRadio[.image] {
                colorRadioButton.state = .mixed
                imageRadioButton.state = .mixed
                backgroundOptionsTabView.selectTabViewItem(at: imageRadioButton.tag)
            }
            backgroundColorWell.color = collectionViewManager.backgroundColor
            backgroundImageView.image = collectionViewManager.backgroundImage
            
        }
    }
    
    @IBAction func backgroundRadioAction(_ sender: NSButton) {
        // select the appropriate background options tab
        backgroundOptionsTabView.selectTabViewItem(at: sender.tag)
        // check if the option key is pressed to allow mixed background state
        let mixedState = NSApp.currentEvent?.modifierFlags.contains(.option) ?? false
        if sender.allowsMixedState,
            mixedState,
            collectionViewManager.backgroundStyle != .defaultStyle,
            let selectedRadioButton = backgroundOptionsBox.backgroundOptionRadio[collectionViewManager.backgroundStyle] {
            // Ok, let's mix the background
            selectedRadioButton.state = .mixed
            sender.state = .mixed
            // set the style representing mixed color + image background
            collectionViewManager.backgroundStyle = .colorImage
        } else if let style = CollectionView.CollectionBackgroundStyle(rawValue: sender.tag) {
            // just set the background style
            collectionViewManager.backgroundStyle = style
        }
    }
    
    // MARK: - actions
    
    @IBAction func backgroundColorAction(_ sender: NSColorWell) {
        collectionViewManager.backgroundColor = sender.color
    }
    
    @IBAction func backgroundImageAction(_ sender: NSImageView) {
        collectionViewManager.backgroundImage = sender.image
    }
    
    @IBAction func noAlignmentAction(_ sender: Any) {
        collectionViewManager.layoutStyle = .free
    }
    
    @IBAction func alignToGridAction(_ sender: Any) {
        collectionViewManager.layoutStyle = .grid
    }
    
    @IBAction func arrangeByNameAction(_ sender: Any) {
        collectionViewManager.layoutStyle = .ordered(OrderKey.name)
    }
    
    @IBAction func arrangeByStatusAction(_ sender: Any) {
        collectionViewManager.layoutStyle = .ordered(OrderKey.hidden)
    }
    
}

/**
 A class to manage background options.
 */
class BackgroundStyleOptionsBox: NSBox {
    
    var backgroundOptionRadio: [CollectionView.CollectionBackgroundStyle : NSButton] = [:]
    
    override func awakeFromNib() {
        guard let radioButtons = contentView?.subviews else {
            return
        }
        radioButtons.forEach {
            if let radioButton = $0 as? NSButton {
                if let backgroundStyle = CollectionView.CollectionBackgroundStyle(rawValue: radioButton.tag) {
                    backgroundOptionRadio[backgroundStyle] = radioButton
                }
            }
        }
    }
    
}

/**
 The controller of list view options.
 */
class ListViewOptionController: NSViewController {
    
    struct OrderKey {
        static let name = "name"
        static let hidden = "hidden"
    }

    @IBOutlet weak var sortMenu: NSPopUpButton!
    @IBOutlet weak var smallRadioButton: NSButton!
    @IBOutlet weak var largeRadioButton: NSButton!
    
    override var representedObject: Any? {
        didSet {
            // sort order
            let tag: Int = {
                guard let key = listViewManager.sortDescriptors[0].key else { return 0 }
                
                switch key {
                case OrderKey.hidden:
                    return 1
                default:  // name
                    return 0
                }
            }()
            sortMenu.selectItem(withTag: tag)
            
            // icon size
            switch listViewManager.iconSize {
            case .small:
                smallRadioButton.state = .on
            case .large:
                largeRadioButton.state = .on
            }
        }
    }

    @objc var listViewManager: ListViewManager {
        return representedObject as! ListViewManager
    }
    
    // MARK: - actions
    
    @IBAction func sortByNameAction(_ sender: Any) {
        if let index = listViewManager.sortDescriptors.firstIndex(where: {
            $0.key == OrderKey.name
        }) {
            listViewManager.sortDescriptors.moveAtTop(elementAt: index)
        } else {
            let sortDescriptor = NSSortDescriptor(key: OrderKey.name, ascending: true, selector: #selector(NSString.localizedCaseInsensitiveCompare(_:)))
            listViewManager.sortDescriptors.insert(sortDescriptor, at: 0)
        }
    }
    
    @IBAction func sortByStatusAction(_ sender: Any) {
        if let index = listViewManager.sortDescriptors.firstIndex(where: {
            $0.key == OrderKey.hidden
        }) {
            listViewManager.sortDescriptors.moveAtTop(elementAt: index)
        } else {
            let sortDescriptor = NSSortDescriptor(key: OrderKey.hidden, ascending: true)
            listViewManager.sortDescriptors.insert(sortDescriptor, at: 0)
        }
    }
    
    @IBAction func iconSizeRadioAction(_ sender: NSButton) {
        if let iconSize = ListViewManager.IconSize(rawValue: sender.tag) {
            listViewManager.iconSize = iconSize
        }
    }

}
