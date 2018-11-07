//
//  Extensions.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 20-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

// MARK: CharacterView extension

//extension String.CharacterView {
extension String {

    /**
     The entire range of characters.
     */
    var range: Range<Index> {
        let start = startIndex
        let end = index(start, offsetBy: count)
        return start..<end
    }
    
}

extension String.UTF16View {
    
    /**
     Get an NSRange from a string index range.
     */
    func nsRange(from range: Range<Index>) -> NSRange {
        let location = indices.distance(from: startIndex, to: range.lowerBound) as Int
        let length = indices.distance(from: range.lowerBound, to: range.upperBound) as Int
        return NSMakeRange(location, length)
    }
    
}

// MARK: String extensions

extension String {
    /**
     An array of string index ranges containing the wanted string.
     - parameter string
     The string we're looking for.
     - returns
     An array of the string index ranges containing the wanted string, or empty if none found.
     */
    func ranges(of string: String) -> [Range<String.Index>] {
        // init empty ranges array
        var ranges = [Range<String.Index>]()
        // find first occurrence of wanted string
        var maybeRange = range(of: string, options: .literal, range: startIndex..<endIndex, locale: nil)
        while let foundRange = maybeRange {
            // if range found add it to ranges array
            ranges.append(foundRange)
            // find next occurrence of wanted string
            maybeRange = range(of: string, options: .literal, range: foundRange.upperBound..<endIndex, locale: nil)
        }
        return ranges
    }
    
    /**
     Swap all the occurrences of a string with another string.
     - parameter string
     The string we want to swap with the other one.
     - parameter otherString
     The other string we want to swap with the first one.
     - returns
     A string with all the occurrences of string replaced with other string, and those of other string replaced with string.
     */
    func swapping(string: String, with otherString: String) -> String {
        // get other string ranges array
        let ranges = self.ranges(of: otherString)
        // replace all string with other string
        var newString = replacingOccurrences(of: string, with: otherString)
        for range in ranges {
            // replace other string with string
            newString = newString.replacingCharacters(in: range, with: string)
        }
        
        return newString
    }
    
    /**
     The entire string range.
     */
//    var range: Range<Index> {
//        return characters.range
//    }
    
    /**
     Get an NSRange from a string index range.
     */
    func nsRange(from range: Range<Index>) -> NSRange {
        guard let start = range.lowerBound.samePosition(in: utf16),
            let end = range.upperBound.samePosition(in: utf16) else { return NSMakeRange(NSNotFound, 0) }
        return utf16.nsRange(from: start..<end)
    }
    
    /**
     Get a string index range from an NSRange.
     */
    func range(from nsRange: NSRange) -> Range<Index>? {
//        guard let range = nsRange.toRange() else { return nil }
        
        if let start = utf16.index(utf16.startIndex, offsetBy: nsRange.location, limitedBy: utf16.endIndex)?
            .samePosition(in: self),
            let end = utf16.index(utf16.startIndex, offsetBy: nsRange.location + nsRange.length, limitedBy: utf16.endIndex)?
                .samePosition(in: self) {
            return start..<end
        }
        
//        if let start = UTF16Index(range.lowerBound).samePosition(in: self),
//            let end = UTF16Index(range.upperBound).samePosition(in: self) {
//            return start..<end
//        }
        
        return nil
    }
    
    /**
     Get a substring from an NSRange.
     */
    func substring(with nsRange: NSRange) -> String? {
        if let range = range(from: nsRange) {
            return String(self[range])  //substring(with: range)
        }
        return nil
    }
    
    /**
     Check if the string is a valid email address
     */
    func isValidEmail(strictFilter: Bool = false) -> Bool {
        let stricterFilter = strictFilter // Discussion http://blog.logichigh.com/2010/09/02/validating-an-e-mail-address/
        let stricterFilterString = "^[A-Z0-9a-z\\._%+-]+@([A-Za-z0-9-]+\\.)+[A-Za-z]{2,4}$";
        let laxString = "^.+@([A-Za-z0-9-]+\\.)+[A-Za-z]{2}[A-Za-z]*$";
        let emailRegex = stricterFilter ? stricterFilterString : laxString;
        let emailTest = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailTest.evaluate(with:self)
    }
    
}

// MARK: CGFloat extensions

extension CGFloat {
    /**
     Try to get a CGFLoat from some value.
     */
    init?(_ value: Any?) {
        // try direct cast
        if let x = value as? CGFloat {
            self.init(x)
        } else if let double = (value as AnyObject).doubleValue {
            // cast failed, try indirect cast
            self.init(double)
        } else {
            return nil
        }
    }
}


// MARK: - Collection extensions

extension Collection { //} where Indices.Iterator.Element == Index {
    /**
     Check if an index is within the range of the receiver.
     */
    public func indexValid(_ index: Index) -> Bool {
        return indices.contains { return $0 == index }
    }
}

// MARK: Array extensions

extension Array {
    /**
     Move an array element from an index to another.
     - parameter index
     The index of the element to move.
     - parameter destinationIndex
     The index where the element will be moved
     - returns
     true if success.
     */
    @discardableResult mutating func move(elementAt index: Int, to destinationIndex: Int) -> Bool {
        guard indexValid(index), indexValid(destinationIndex) else { return false }
        let element = remove(at: index)
        insert(element, at: destinationIndex)
        return true
    }
    
    /**
     Move an element at the top of the array.
     - parameter index
     The index of the element to move.
     - returns
     true if success.
     */
   @discardableResult mutating func moveAtTop(elementAt index: Int) -> Bool {
        guard index > 0 else { return true }
        return move(elementAt: index, to: 0)
    }
    
    /**
     Move an element at the bottom of the array.
     - parameter index
     The index of the element to move.
     - returns
     true if success.
     */
    @discardableResult mutating func moveToBottom(elementAt index: Int) -> Bool {
        guard index < count - 1 else { return true }
        return move(elementAt: index, to: count - 1)
    }
}

// MARK: - Undo Manager extensions

extension UndoManager {
    
    /**
     Set the action name only if not currently undoing.
     */
    func setActionNameIfNotUndoing(_ name: String) {
        if !isUndoing {
            setActionName(name)
        }
    }

}

// MARK: - Pasteboard

extension NSPasteboard.PasteboardType {
    static var fileUrlType: NSPasteboard.PasteboardType {
        if #available(OSX 10.13, *) {
            return .fileURL
        } else {
            // Fallback on earlier versions
            return NSPasteboard.PasteboardType(rawValue: kUTTypeFileURL as String)
        }
    }
}

