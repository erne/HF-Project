//
//  LicenseAgreementViewController.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 11-06-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Cocoa

class LicenseAgreementViewController: NSViewController {
    
    dynamic var messageUrl: URL?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do view setup here.
        if let licenseAgreementURL = Bundle.main.url(forResource: "LicenseAgreement", withExtension: "rtf") {
            messageUrl = licenseAgreementURL
        }
        title = NSLocalizedString("License Agreement", comment:"License Agreement Window Title")
    }

    @IBAction func dismiss(_ sender: Any) {
        view.window?.windowController?.close()
    }
    
}
