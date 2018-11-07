//
//  PasswordViewController.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 23-04-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 Protocol for password controller delegate.
 */
protocol PasswordDelegate: AnyObject {
    func passwordSet(_ password: String?)
    func passwordSetCanceled()
}

/**
 A controller for setting and asking a password.
 */
class PasswordViewController: NSViewController {
    
    /**
     The controller mode.
     */
    enum PassMode {
        case ask
        case set
    }
    
    /**
     The set password step.
     */
    enum Step {
        case waitingInput
        case verifyingInput
    }
   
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

    /**
     The controller mode.
     */
    private var mode = PassMode.ask
    /**
     How many attempts have been made to enter the password.
     */
    private var attempts = 0
    /**
     The set password step.
     */
    private var step = Step.waitingInput
    /**
     The password that must be matched by user input.
     */
    private var password: String? = nil
    /**
     The handler executed on completion, the password string will be passed as parameter.
     */
    private var completionHandler: ((String?) -> ())? = nil
    
    // MARK: - Private functions
    
    // MARK: Interface
    
    /**
     Set the lock image.
     - parameter value
     Lock locked if true, unlocked if false.
     */
    private func lockIcon(_ value: Bool) {
        if value {
            lockIconView.image = NSImage(named: NSImage.Name.lockLockedTemplate)
        } else {
            lockIconView.image = NSImage(named: NSImage.Name.lockUnlockedTemplate)
        }
    }
    
    /**
     Vibrate the lock image to signal to the user that wrong password has been entered.
     */
    private func vibrate() {
        // set the starting frame
        let startFrame = lockIconView.frame
        // set left frame
        let leftFrame = NSRect(x: startFrame.origin.x - 10, y: startFrame.origin.y, width: startFrame.width, height: startFrame.height)
        // set right frame
        let rightFrame = NSRect(x: startFrame.origin.x + 10, y: startFrame.origin.y, width: startFrame.width, height: startFrame.height)
        
        // build vibrate animations dictionaries
        let leftAnimation = [NSViewAnimation.Key.target: lockIconView,
                             NSViewAnimation.Key.startFrame: startFrame,
                             NSViewAnimation.Key.endFrame: leftFrame] as [NSViewAnimation.Key : Any]
        let rightAnimation = [NSViewAnimation.Key.target: lockIconView,
                              NSViewAnimation.Key.startFrame: leftFrame,
                              NSViewAnimation.Key.endFrame: rightFrame] as [NSViewAnimation.Key : Any]
        let endAnimation = [NSViewAnimation.Key.target: lockIconView,
                            NSViewAnimation.Key.startFrame: rightFrame,
                            NSViewAnimation.Key.endFrame: startFrame] as [NSViewAnimation.Key : Any]
        
        // group them in the animation array
        let animations = [leftAnimation, rightAnimation, endAnimation]
        
        // create the animation
        let animation = NSViewAnimation(viewAnimations: animations)
        // set the animation behavior
        animation.duration = 0.20
        animation.animationCurve = .easeInOut
        animation.frameRate = 25
        animation.animationBlockingMode = .nonblockingThreaded
        
        // let's run
        animation.start()
        
    }
    
    // MARK: Process
    
    /**
     Perform the appropriate procedures to set a new password.
     */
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
            passwordCaption.stringValue = Localizable.reenterPassword.localizedString()
            
        case .verifyingInput:
            // second step completed, user entered again the password for confirmation
            if password == passwordField.stringValue {
                // password match, pass it to the delegate
                delegate?.passwordSet(password)
                // dismiss the view
                close(with: NSApplication.ModalResponse.OK)
                // execute the completion handler, if any
                completionHandler?(password)
            } else {
                // the entered passwords do not match, keep asking
                NSSound.beep()
                // animate the lock
                vibrate()
                // clear password field
                passwordField.stringValue = ""
            }
        }
    }
    
    /**
     Perform the appropriate procedures to verify if the entered password is correct.
     */
    private func verifyPassword() {
        if password == passwordField.stringValue {
            // user entered correct password, end the modal session with OK code
            lockIcon(false)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                self.close(with: NSApplication.ModalResponse.OK)
            }
        } else {
            // user entered incorrect password
            if attempts == 3 {
                // 3 attempts is the max allowed, end the modal session with Cancel code
                close(with: NSApplication.ModalResponse.stop)
            } else {
                // increment the attempts count
                attempts += 1
                // complain aurally
                NSSound.beep()
                // complain visually
                vibrate()
            }
        }
    }
    
    /**
     Dismiss the password view.
     - parameter response
     The password operation result.
     */
    func close(with response: NSApplication.ModalResponse) {
        if let presenting = presenting {
            // some controller is presenting us, defer to it the dismissing task
            presenting.dismissViewController(self)
        } else {
            // stop modal and pass the response
            self.view.window?.close()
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
            passwordCaption.stringValue = Localizable.enterPassword.localizedString()
            
        case .set:
            lockIcon(false)
            passwordCaption.stringValue = Localizable.setPassword.localizedString()

        }
        
    }
    
    // MARK: - Public functions
    
    /**
     Set a new password.
     - parameter controller
     The view controller presenting the password view.
     - parameter delegate
     The password view delegate.
     - parameter completionHandler
     An optional block of code to be executed when password has been set, the password string will be passed as parameter.
     */
    open func setPassword(from controller: NSViewController, delegate: PasswordDelegate? = nil, completionHandler: ((String?) -> ())?) {
        // set the delegate
        self.delegate = delegate
        // set the handler
        self.completionHandler = completionHandler
        
        // set initial props
        step = .waitingInput
        mode = .set
        
        // use the passed controller to present our view as a sheet
        controller.presentViewControllerAsSheet(self)
        
    }
    
    /**
     Ask the user to enter a password.
     - parameter password
     The password that the user input must match.
     */
    open func askPassword(_ password: String) -> NSApplication.ModalResponse {
        
        // reset props
        // attempts = 0 // shouldn't be needed
        
        self.password = password
        mode = .ask
        
        // when asking for password use a modal window
        let window = NSWindow(contentViewController: self)
        window.styleMask = [.titled]
        window.title = Localizable.passwordWindowTitle.localizedString()
        return NSApp.runModal(for: window)
        
    }
    
    // MARK: - Actions
    
    @IBAction func okAction(_ sender: NSButton) {
        
        switch mode {
        case .ask:
            // verify password for access
            verifyPassword()
        case .set:
            // set a new password
            acceptPassword()
        }
        
    }
    
    @IBAction func cancelAction(_ sender: NSButton) {
        // dismiss the password view
        close(with: NSApplication.ModalResponse.cancel)
        // call the completion handler, if any
        completionHandler?(nil)
    }
    
}
