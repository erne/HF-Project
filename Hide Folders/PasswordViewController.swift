//
//  PasswordViewController.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 23-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

enum PassMode {
    case ask
    case set
}

enum Step {
    case waitingInput
    case verifyingInput
}

protocol PasswordDelegate: AnyObject {
    func passwordSet(_ password: String?)
    func passwordSetCanceled()
}

class PasswordViewController: NSViewController {
    
    /*!
     Hook to the image view used to display the lock icon.
     */
    @IBOutlet weak var lockIconView: NSImageView!
 
    /*!
     Hook to the text field used to display the caption of the screen.
     */
    @IBOutlet weak var passwordCaption: NSTextField!
    
    /*!
     Hook to the secure text field used to enter the password.
     */
    @IBOutlet weak var passwordField: NSSecureTextField!

    /*!
     A delegate object conforming to the NPPasswordControllerDelegate protocol.
     */
    weak var delegate: PasswordDelegate?

    private var mode = PassMode.ask
    private var attempts = 0
    private var step = Step.waitingInput
    private var password: String? = nil
    private var completionHandler: ((String?) -> ())? = nil
    
    // MARK: - Private functions
    
    // MARK: Interface
    
    private func lockIcon(_ value: Bool) {
        if value {
            lockIconView.image = NSImage(named: NSImageNameLockLockedTemplate)
        } else {
            lockIconView.image = NSImage(named: NSImageNameLockUnlockedTemplate)
        }
    }
    
    private func vibrate() {
        // set the starting frame
        let startFrame = lockIconView.frame
        // set left frame
        let leftFrame = NSRect(x: startFrame.origin.x - 10, y: startFrame.origin.y, width: startFrame.width, height: startFrame.height)
        // set right frame
        let rightFrame = NSRect(x: startFrame.origin.x + 10, y: startFrame.origin.y, width: startFrame.width, height: startFrame.height)
        
        // build vibrate animations dictionaries
        let leftAnimation = [NSViewAnimationTargetKey: lockIconView,
                             NSViewAnimationStartFrameKey: startFrame,
                             NSViewAnimationEndFrameKey: leftFrame] as [String : Any]
        let rightAnimation = [NSViewAnimationTargetKey: lockIconView,
                              NSViewAnimationStartFrameKey: leftFrame,
                              NSViewAnimationEndFrameKey: rightFrame] as [String : Any]
        let endAnimation = [NSViewAnimationTargetKey: lockIconView,
                            NSViewAnimationStartFrameKey: rightFrame,
                            NSViewAnimationEndFrameKey: startFrame] as [String : Any]
        
        // group them in the animation array
        let animations = [leftAnimation, rightAnimation, endAnimation]
        
        // create the animation
        let animation = NSViewAnimation(viewAnimations: animations)
        // set the animation behavior
        animation.duration = 0.25
        animation.animationCurve = .easeInOut
        animation.frameRate = 25
        animation.animationBlockingMode = .nonblockingThreaded
        
        // let's run
        animation.start()
        
    }
    
    // MARK: Process
    
    private func acceptPassword() {
        switch step {
        case .waitingInput:
            // first step completed
            // flag for next step
            step = .verifyingInput
            // store user input in internal var
            password = passwordField.stringValue
            // clear password field
            passwordField.stringValue = ""
            // show closed lock icon
            lockIcon(true)
            // ask again for confirmation
            passwordCaption.stringValue = NSLocalizedString("Please re-enter the password:", comment: "Re-enter Password Caption")
            
        case .verifyingInput:
            // second step completed, user entered again the password for confirmation
            if password == passwordField.stringValue {
                // password match, pass it to the delegate
                delegate?.passwordSet(password)
                close(withResponse: NSModalResponseOK)
                completionHandler?(password)
            } else {
                // the entered passwords do not match, keep asking
                NSBeep()
                // animate the lock
                vibrate()
                // clear password field
                passwordField.stringValue = ""
            }
        }
    }
    
    private func verifyPassword() {
        if password == passwordField.stringValue {
            // user entered correct password, end the modal session with OK code
            lockIcon(false)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.50) {
                self.close(withResponse: NSModalResponseOK)
            }
        } else {
            // user entered incorrect password
            if attempts == 3 {
                // 3 attempts is the max allowed, end the modal session with Cancel code
                close(withResponse: NSModalResponseStop)
            } else {
                // increment the attempts count
                attempts += 1
                // complain aurally
                NSBeep()
                // complain visually
                vibrate()
            }
        }
    }
    
    func close(withResponse response: NSModalResponse) {
        if let presenting = presenting {
            presenting.dismissViewController(self)
        } else {
            NSApp.stopModal(withCode: response)
        }
    }
   
    // MARK: - Override functions
   
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do view setup here.
        switch mode {
        case .ask:
            lockIcon(true)
            passwordCaption.stringValue = NSLocalizedString("Please enter the password:", comment: "Enter Password Caption")
            
        case .set:
            lockIcon(false)
            passwordCaption.stringValue = NSLocalizedString("Please enter the new password:", comment: "Enter New Password Caption")

        }
        
    }
    
    // MARK: - Public functions
    
    open func setPassword(forViewController controller: NSViewController, delegate: PasswordDelegate? = nil, completionHandler: ((String?) -> ())?) {
        // set the delegate
        self.delegate = delegate
        // set the handler
        self.completionHandler = completionHandler
        
        // reset props
        step = .waitingInput
        mode = .set
        
        controller.presentViewControllerAsSheet(self)
        
    }
    
    open func askPassword(_ password: String) -> NSModalResponse {
        
        // reset props
        // attempts = 0 // shouldn't be needed
        
        self.password = password
        mode = .ask
        
        // when asking for password use a modal window
        let window = NSWindow(contentViewController: self)
        window.title = NSLocalizedString("Hide Folders Password", comment: "Hide Folders Password")
        window.styleMask = [.titled]
        return NSApp.runModal(for: window) // == NSModalResponseOK
        
    }
    
    // MARK: - Actions
    
    @IBAction func okAction(_ sender: NSButton) {
        
        switch mode {
        case .ask:
            // verify password for access
            verifyPassword()
        case .set:
            acceptPassword()
        }
        
        //        delegate?.passwordSet(nil)
        //
        //        if let presenting = presenting {
        //            presenting.dismissViewController(self)
        //        } else {
        //            NSApp.stopModal(withCode: NSModalResponseOK)
        //        }
        
    }
    
    @IBAction func cancelAction(_ sender: NSButton) {
        close(withResponse: NSModalResponseCancel)
        completionHandler?(nil)
//        if let presenting = presenting {
//            presenting.dismissViewController(self)
////            delegate?.passwordSetCanceled()
//        } else {
//            close(withResponse: NSModalResponseCancel)
//        }
    }
    
}
