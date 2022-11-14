//
//  LicenseAgreementViewController.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 11-06-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

/**
 A controller to display a window with the license agreement text.
 */
class LicenseAgreementViewController: NSViewController {
    
    /**
     The URL of the RTF file containing the text to display
     */
    @objc dynamic var messageUrl: URL?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do view setup here.
        if let licenseAgreementURL = Bundle.main.url(forResource: "LicenseAgreement", withExtension: "rtf") {
            messageUrl = licenseAgreementURL
        }
        title = Localizable.licenseAgreementWindowTitle.localizedString()
    }

    @IBAction func dismiss(_ sender: Any) {
        view.window?.windowController?.close()
    }
    
}
