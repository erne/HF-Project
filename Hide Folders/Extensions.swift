//
//  Extensions.swift
//  Hide Folders
//
//  Created by Ernesto Giannotta on 20-03-17.
//  Copyright © 2017 Altomac. All rights reserved.
//

import Foundation

// MARK: CharacterView extension

extension String.CharacterView {
    
    var range: Range<Index> {
        let start = startIndex
        let end = index(start, offsetBy: count)
        return start..<end
    }
    
}

extension String.UTF16View {
    
    func nsRange(from range: Range<Index>) -> NSRange {
        let location = indices.distance(from: startIndex, to: range.lowerBound) as Int
        let length = indices.distance(from: range.lowerBound, to: range.upperBound) as Int
        return NSMakeRange(location, length)
    }
    
}

// MARK: String extensions

extension String {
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
    
    var range: Range<Index> {
        return characters.range
    }
    
    func nsRange(from range: Range<Index>) -> NSRange {
        let start = range.lowerBound.samePosition(in: utf16)
        let end = range.upperBound.samePosition(in: utf16)
        return utf16.nsRange(from: start..<end)
    }
    
    func range(from nsRange: NSRange) -> Range<Index>? {
        guard let range = nsRange.toRange() else { return nil }
        
        if let start = UTF16Index(range.lowerBound).samePosition(in: self),
            let end = UTF16Index(range.upperBound).samePosition(in: self) {
            return start..<end
        }
        
        return nil
    }
    
    func substring(with nsRange: NSRange) -> String? {
        if let range = range(from: nsRange) {
            return substring(with: range)
        }
        return nil
    }
    
}

// MARK: CGFloat extensions

extension CGFloat {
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

extension Collection where Indices.Iterator.Element == Index {
    public func indexValid(_ index: Index) -> Bool {
        return indices.contains { return $0 == index }
    }
}

// MARK: Array extensions

extension Array {
    @discardableResult mutating func move(elementAt index: Int, to destinationIndex: Int) -> Bool {
        guard indexValid(index), indexValid(destinationIndex) else { return false }
        let element = remove(at: index)
        insert(element, at: destinationIndex)
        return true
    }
    
    @discardableResult mutating func moveAtTop(elementAt index: Int) -> Bool {
        guard index > 0 else { return true }
        return move(elementAt: index, to: 0)
    }
    
    @discardableResult mutating func moveToBottom(elementAt index: Int) -> Bool {
        guard index < count - 1 else { return true }
        return move(elementAt: index, to: count - 1)
    }
}

// MARK: - Undo Manager extensions

extension UndoManager {
    
    func setActionNameIfNotUndoing(_ name: String) {
        if !isUndoing {
            setActionName(name)
        }
    }

}

