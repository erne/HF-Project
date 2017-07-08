//
//  ViewOptionsController.swift
//  Hide Folders
//
//  Created by Erne on 03-05-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

class ViewOptionsController: NSTabViewController {

    var setupComplete = false
    
    var viewController: ViewController {
        return representedObject as! ViewController
    }
    
    var originalSize = [String: NSSize]()
    
    let collectionViewOptionsIdentifier = "CollectionViewOptionsTab"
    let listViewOptionsIdentifier = "ListViewOptionsTab"
    let selectedTabViewItemIndexKey = "selectedTabViewItemIndex"
    
    var tabItemIndexChangedContext = 0
    
    override var representedObject: Any? {
        didSet {
            if !isViewLoaded { return }
            
            setup()
        }
    }
    
    func setup() {
        guard let _ = representedObject else { return }
        
        for tabViewItem in tabViewItems {
            switch tabViewItem.identifier as! String {
            case collectionViewOptionsIdentifier:
                tabViewItem.viewController?.representedObject = viewController.collectionViewController.collectionViewManager
            case listViewOptionsIdentifier:
                tabViewItem.viewController?.representedObject = viewController.listViewController.listViewManager
            default:
                break
            }
        }
        selectedTabViewItemIndex = viewController.selectedTabViewItemIndex
        viewController.addObserver(self, forKeyPath: selectedTabViewItemIndexKey, options: .new, context: &tabItemIndexChangedContext)
        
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
        if let viewController = representedObject as? ViewController {
            viewController.removeObserver(self, forKeyPath: selectedTabViewItemIndexKey)
        }
    }
    
    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        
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
            selectedTabViewItemIndex = index
        }
    }
    
}

class IconsViewOptionsController: NSViewController {
    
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
    
    @IBAction func backgroundRadioAction(_ sender: NSButton) {
        backgroundOptionsTabView.selectTabViewItem(at: sender.tag)
        let mixedState = NSApp.currentEvent?.modifierFlags.contains(.option) ?? false
        if sender.allowsMixedState,
            mixedState,
            collectionViewManager.backgroundStyle != .white,
            let selectedRadioButton = backgroundOptionsBox.backgroundOptionRadio[collectionViewManager.backgroundStyle] {
            selectedRadioButton.state = NSMixedState
            sender.state = NSMixedState
            collectionViewManager.backgroundStyle = .colorImage
        } else if let style = CollectionView.BackgroundStyle(rawValue: sender.tag) {
            collectionViewManager.backgroundStyle = style
        }
    }
    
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
   
    var collectionViewManager: CollectionViewManager {
        return representedObject as! CollectionViewManager
    }
    
    override var representedObject: Any? {
        didSet {
            // layout style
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
            
            // background
            if let backgroundOptionRadio = backgroundOptionsBox.backgroundOptionRadio[collectionViewManager.backgroundStyle] {
                backgroundOptionRadio.state = NSOnState
                backgroundOptionsTabView.selectTabViewItem(at: backgroundOptionRadio.tag)
            } else if collectionViewManager.backgroundStyle == .colorImage,
                let colorRadioButton = backgroundOptionsBox.backgroundOptionRadio[.color],
                let imageRadioButton = backgroundOptionsBox.backgroundOptionRadio[.image] {
                colorRadioButton.state = NSMixedState
                imageRadioButton.state = NSMixedState
                backgroundOptionsTabView.selectTabViewItem(at: imageRadioButton.tag)
            }
            backgroundColorWell.color = collectionViewManager.backgroundColor
            backgroundImageView.image = collectionViewManager.backgroundImage
            
        }
    }
    
}

class BackgroundStyleOptionsBox: NSBox {
    
    var backgroundOptionRadio: [CollectionView.BackgroundStyle : NSButton] = [:]
    
    override func awakeFromNib() {
        guard let radioButtons = contentView?.subviews else {
            return
        }
        radioButtons.forEach {
            if let radioButton = $0 as? NSButton {
                if let backgroundStyle = CollectionView.BackgroundStyle(rawValue: radioButton.tag) {
                    backgroundOptionRadio[backgroundStyle] = radioButton
                }
            }
        }
    }
    
}

//extension Array {
//    func moving(_ element: Element, at index: Int, defaultElement: Element = nil) -> [Element] {
//        <#function body#>
//    }
//}

class ListViewOptionController: NSViewController {
    
    struct OrderKey {
        static let name = "name"
        static let hidden = "hidden"
    }

    @IBOutlet weak var sortMenu: NSPopUpButton!
    @IBOutlet weak var smallRadioButton: NSButton!
    @IBOutlet weak var largeRadioButton: NSButton!
    
    @IBAction func sortByNameAction(_ sender: Any) {
        if let index = listViewManager.sortDescriptors.index(where: {
            $0.key == OrderKey.name
        }) {
            listViewManager.sortDescriptors.moveAtTop(elementAt: index)
        } else {
            let sortDescriptor = NSSortDescriptor(key: OrderKey.name, ascending: true, selector: #selector(NSString.localizedCaseInsensitiveCompare(_:)))
            listViewManager.sortDescriptors.insert(sortDescriptor, at: 0)
        }
    }
    
    @IBAction func sortByStatusAction(_ sender: Any) {
        if let index = listViewManager.sortDescriptors.index(where: {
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
                smallRadioButton.state = NSOnState
            case .large:
                largeRadioButton.state = NSOnState
            }
        }
    }

    var listViewManager: ListViewManager {
        return representedObject as! ListViewManager
    }
    
}
