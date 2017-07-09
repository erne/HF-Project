//
//  AboutViewController.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 18-06-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 The controller for app about.
 */
class AboutViewController: NSViewController {

    /**
     Time between animation frames.
     */
    static let scrollDelay:TimeInterval = 0.03
    /**
     Amount to scroll in each animation frame.
     */
    static let scrollPixels: CGFloat = 1.00

    /**
     The hook to the scrolling text view.
     */
    @IBOutlet var textScrollView: NSTextView!
    
    /**
     The actual text that we're going to scroll.
     */
    dynamic private var textToScroll: NSAttributedString? = nil
    
    /**
     The text we want to scroll, needs to be adjusted internally by the class.
     */
    var text: NSAttributedString? = nil {
        didSet {
            // adjust the text.
            adjustTextToScroll()
        }
    }
    
    /**
     The timer that will animate the scrolling.
     */
    private var scrollingTimer: Timer? = nil
    /**
     Keep track of scroll position.
     */
    private var currentScrollAmount: CGFloat = 0.0
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do view setup here.
        
        setupText()
        
        adjustTextToScroll()
        
    }
    
    override func viewDidAppear() {
        guard let window = view.window else { return }
        
        window.title = NSLocalizedString("About Hide Folders", comment: "About Hide Folders")
        
        window.backgroundColor = .white
        
        startScrollingAnimation()

    }
    
    override func viewWillDisappear() {
        
        stopScrollingAnimation()
        
    }
    
    /**
     Retrieve the text to display from a file in the bundle, must be an RTF file named "AboutText.rtf".
     */
    private func setupText() {
        // get the correct about file path in main bundle
        guard let aboutTextUrl = Bundle.main.url(forResource: "AboutText", withExtension: "rtf"),
            let aboutText = try? NSMutableAttributedString(url: aboutTextUrl, documentAttributes: nil) else { return }
        
        // look for the version placeholder
        if let range = aboutText.string.range(of: "<versionString>"),
            let versionString = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
            // replace it with current version string
            aboutText.replaceCharacters(in: aboutText.string.nsRange(from: range), with: versionString)
        }
        
        // set the text prop
        text = NSAttributedString(attributedString: aboutText)
        
    }
    
    /**
     Will adjust the test to be scrolled adding appropriate blank lines at the top and bottom of the text.
     */
    private func adjustTextToScroll() {
        guard let _ = text else { return }
        
        // get a mutable instance of the text to display
        let textToDisplay = NSMutableAttributedString(attributedString: text!)
        
        // get the font attributes for the first character in text
        let fontAttributes = textToDisplay.fontAttributes(in: NSMakeRange(0, 1))
        // use this font for generating new lines
        let newLineFont = fontAttributes[NSFontAttributeName] as? NSFont ?? NSFont.systemFont(ofSize: NSFont.systemFontSize())
        let newLine = NSAttributedString(string: "\n", attributes: fontAttributes)
        
        // calculate the height of the font used for the new lines
        let lineHeight = newLineFont.ascender - newLineFont.descender
        
        // divide the height of the scroll view by the new lines height to calculate the lines to add
        let blankLinesCount = Int(ceil(textScrollView.bounds.height.divided(by: lineHeight)))
        
        // add new lines at top and bottom
        (0..<blankLinesCount).forEach {_ in
            textToDisplay.insert(newLine, at: 0)
            textToDisplay.append(newLine)
        }

        textToScroll = NSAttributedString(attributedString: textToDisplay)
        
    }
    
    private func startScrollingAnimation() {
        guard scrollingTimer == nil else { return } // timer already set

        // set up the scrolling timer
        scrollingTimer = Timer.scheduledTimer(timeInterval: type(of: self).scrollDelay,
                                              target: self,
                                              selector: #selector(scrollOneUnit),
                                              userInfo: nil,
                                              repeats: true)
    }
    
    private func stopScrollingAnimation() {
        scrollingTimer?.invalidate()
        scrollingTimer = nil
    }
    
    /**
     Must be marked @objc to be called by the timer selector.
     */
    @objc private func scrollOneUnit() {
        currentScrollAmount += type(of: self).scrollPixels
        setScrollAmount(currentScrollAmount)
    }
    
    /**
     Update the current scroll prop, appropriately resetting it when bottom of text is reached.
     */
    private func setScrollAmount(_ amount: CGFloat) {
        //	Scroll so that (0, amount) is at the upper left corner of the scroll view
        //	(in other words, so that the top 'newAmount' pixels of the text
        //	 is hidden).
        textScrollView.scroll(NSPoint(x: 0.0, y: amount))
        
        if textScrollView.visibleRect.origin.y < amount {
            //  we have reached the bottom of the visible text, let's start over
            currentScrollAmount = 0
        }
        
        //	Find where the scrollview’s bounds are, then convert to panel’s coordinates
        if let scrollViewFrame = textScrollView.enclosingScrollView?.frame {
            //	Redraw everything which overlaps it.
            view.setNeedsDisplay(scrollViewFrame)
        }
    }
    
}
/**
 NSTextview subclass that will prevent any user interaction. 
 */
class AutoScrollTextView: NSTextView {
    
    override var acceptsFirstResponder: Bool {
        return false
    }
    
}
