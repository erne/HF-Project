//
//  Codable Support.swift
//  Dynamic DB
//
//  Created by Erne on 17-12-17.
//  Copyright © 2017 Cool Runnings Software. All rights reserved.
//

import Cocoa

/**
 Allow use of a simple string as Coding key.
 */
extension String: CodingKey {
    public init?(stringValue: String) {
        self = stringValue
    }
    public var stringValue: String {
        return self
    }
    public init?(intValue: Int) {
        self = String(intValue)
    }
    public var intValue: Int? {
        return Int(self)
    }
}

/**
 A protocol to allow coding of Raw Representable stuff.
 Should work out of the box but for some strange reason seems failing encoding root objects.
 Seems to work fine for nested objects though.
 */
public protocol CodableRawRepresentable: RawRepresentable, Codable {
}

/**
 Handle the coding work for Raw Representable stuff that have a codable Raw Value.
 */
extension CodableRawRepresentable where Self.RawValue: Codable {
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: String.self)
        let value = try values.decode(RawValue.self, forKey: "value")
        if let enumValue = Self(rawValue: value) {
            self = enumValue
        } else {
            throw(DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "“\(value)” is an invalid representation")))
        }
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: String.self)
        try container.encode(rawValue, forKey: "value")
    }
}

/**
 Helper protocol to allow Coding compliance for Class objects whose source is not available.
 Can't be accomplished in an extension since the init(from: Decoder) requirement needs to be implemented in the class itself.
 */
//protocol CodableObjectWrapper: Codable {
//    typealias NSCodableObject = NSObjectProtocol & NSCoding
//    var object: NSCodableObject { get }
//    init(_ object: NSCodableObject) throws
//}
//
//extension CodableObjectWrapper {
//    init(from decoder: Decoder) throws {
//        let values = try decoder.container(keyedBy: String.self)
//        let data = try values.decode(Data.self, forKey: "data")
//        if let object = NSKeyedUnarchiver.unarchiveObject(with: data) as? NSCodableObject {
//            try self.init(object)
//        } else {
//            throw DecodingError.dataCorruptedError(forKey: "data", in: values, debugDescription: "cannot decode data into object")
//        }
//    }
//    func encode(to encoder: Encoder) throws {
//        let data = NSKeyedArchiver.archivedData(withRootObject: object)
//        var container = encoder.container(keyedBy: String.self)
//        try container.encode(data, forKey: "data")
//    }
//}

/**
 Helper protocol to allow Coding compliance for Class objects whose source is not available.
 Can't be accomplished in an extension since the init(from: Decoder) requirement needs to be implemented in the class itself.
 */
protocol CodableAnyWrapper: Codable {
    var object: NSCoding { get }
    init(_ object: Any) throws
}

extension CodableAnyWrapper {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: String.self)
        let data = try values.decode(Data.self, forKey: "data")
        let object = try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(data)
        try self.init(object as Any)
//            (with: data) as Any)
    }
    func encode(to encoder: Encoder) throws {
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: object, requiringSecureCoding: false) {
            //        (withRootObject: object)
            var container = encoder.container(keyedBy: String.self)
            try container.encode(data, forKey: "data")
        }
    }
}

// MARK: - Concrete implementations of CodableAnyWrapper.

/**
 Represent Any object in a codable fashion.
 */
struct CodableAny: CodableAnyWrapper {
    var object: NSCoding
    
    init(_ object: Any) throws {
        guard let object = object as? NSCoding else {
            throw DecodingError.typeMismatch(CodableAny.self, DecodingError.Context(codingPath: [], debugDescription: "object does not conform to NSCoding"))
        }
        self.object = object
    }
}

extension NSObject {
    var codableObject: CodableAny? {
        return try? CodableAny(self)
    }
}

extension Encodable {
    var encodedData: Data? {
        try? JSONEncoder().encode(self)
    }
}

extension Decodable {
    init(from data: Data) throws {
        self = try JSONDecoder().decode(Self.self, from: data)
    }
}

/**
 Make codable a Dictionary with Any value that conforms to NSCoding.
 Unsafe since silently fails to code values not conforming to NSCoding, even if Codable.
 */
typealias HashCodable = Hashable & Codable
struct CodableAnyDictionary<K: HashCodable> {
    init(_ dictionary: [K : CodableAny]) {
        _dictionary = dictionary
    }
    
    private var _dictionary: [K : CodableAny]
}

extension CodableAnyDictionary: Codable {
    static func codableDictionary(from dictionary: [K: Any]) -> [K: CodableAny] {
        return dictionary.reduce(into: [K: CodableAny]()) { (result, pair) in
            do {
                result[pair.key] = try CodableAny(pair.value)
            } catch {
                return
            }
        }
    }
    
    static func anyDictionary(from dictionary: [K: CodableAny]) -> [K: Any] {
        return dictionary.reduce([K: Any]()) { (result, pair) -> [K: Any] in
            var result = result
            result[pair.key] = pair.value.object
            return result
        }
    }
    
    var dictionary: [K: Any] {
        return CodableAnyDictionary.anyDictionary(from: _dictionary)
    }
    
    init(_ dictionary: [K: Any]) {
        self.init(CodableAnyDictionary.codableDictionary(from: dictionary))
    }
}

//struct CodableArray<T: Codable> {
//    private var _array: [T]
//
//    init(_ array: [T]) {
//        _array = array
//    }
//}
//
//extension CodableArray: Codable {
//}

/**
 Useful common types in a codable fashion.
 */
struct CodableColor {
    let color: NSColor
    init(_ color: NSColor) {
        self.color = color
    }
}

extension CodableColor: CodableAnyWrapper {
    var object: NSCoding {
        return color
    }
    
    init(_ object: Any) throws {
        guard let color = object as? NSColor else {
            throw DecodingError.typeMismatch(NSColor.self, DecodingError.Context(codingPath: [], debugDescription: "expected color but got \(type(of: object))"))
        }
        self.init(color)
    }
}

extension NSColor {
    var codableColor: CodableColor {
        return CodableColor(self)
    }
}

//-------------------------

struct CodableFont {
    let font: NSFont
    init(_ font: NSFont) {
        self.font = font
    }
}

extension CodableFont: CodableAnyWrapper {
    var object: NSCoding {
        return font
    }
    
    init(_ object: Any) throws {
        guard let font = object as? NSFont else {
            throw DecodingError.typeMismatch(NSFont.self, DecodingError.Context(codingPath: [], debugDescription: "expected font but got \(type(of: object))"))
        }
        self.init(font)
    }
}

extension NSFont {
    var codableFont: CodableFont {
        return CodableFont(self)
    }
}

//-------------------------

struct CodableFormatter {
    let formatter: Formatter
    init(_ formatter: Formatter) {
        self.formatter = formatter
    }
}

extension CodableFormatter: CodableAnyWrapper {
    var object: NSCoding {
        return formatter
    }
    
    init(_ object: Any) throws {
        guard let formatter = object as? Formatter else {
            throw DecodingError.typeMismatch(Formatter.self, DecodingError.Context(codingPath: [], debugDescription: "expected formatter but got \(type(of: object))"))
        }
        self.init(formatter)
    }
}

extension Formatter {
    var codableFormatter: CodableFormatter {
        return CodableFormatter(self)
    }
}

//-------------------------

struct CodableImage {
    let image: NSImage
    init(_ image: NSImage) {
        self.image = image
    }
}

extension CodableImage: CodableAnyWrapper {
    var object: NSCoding {
        return image
    }
    
    init(_ object: Any) throws {
        guard let image = object as? NSImage else {
            throw DecodingError.typeMismatch(NSFont.self, DecodingError.Context(codingPath: [], debugDescription: "expected image but got \(type(of: object))"))
        }
        self.init(image)
    }
}

extension NSImage {
    var codableImage: CodableImage {
        return CodableImage(self)
    }
}

struct CodableSortDescriptor {
    let sortDescriptor: NSSortDescriptor
    init(_ sortDescriptor: NSSortDescriptor) {
        self.sortDescriptor = sortDescriptor
    }
}

extension CodableSortDescriptor: CodableAnyWrapper {
    var object: NSCoding {
        return sortDescriptor
    }
    
    init(_ object: Any) throws {
        guard let sortDescriptor = object as? NSSortDescriptor else {
            throw DecodingError.typeMismatch(NSFont.self, DecodingError.Context(codingPath: [], debugDescription: "expected sort descriptor but got \(type(of: object))"))
        }
        self.init(sortDescriptor)
    }
}

extension NSSortDescriptor {
    var codableSortDescriptor: CodableSortDescriptor {
        return CodableSortDescriptor(self)
    }
}

struct CodableFetchRequest {
    let fetchRequest: NSFetchRequest<NSFetchRequestResult>
    init(_ fetchRequest: NSFetchRequest<NSFetchRequestResult>) {
        self.fetchRequest = fetchRequest
    }
}

extension CodableFetchRequest: CodableAnyWrapper {
    var object: NSCoding {
        return fetchRequest
    }
    
    init(_ object: Any) throws {
        guard let fetchRequest = object as? NSFetchRequest<NSFetchRequestResult> else {
            throw DecodingError.typeMismatch(NSFont.self, DecodingError.Context(codingPath: [], debugDescription: "expected fetch request but got \(type(of: object))"))
        }
        self.init(fetchRequest)
    }
}

extension NSFetchRequest where ResultType == NSFetchRequestResult {
    var codableFetchRequest: CodableFetchRequest {
        return CodableFetchRequest(self)
    }
}

//-------------------------

struct CodableEdgeInsets {
    let edgeInsets: NSEdgeInsets
    init(_ edgeInsets: NSEdgeInsets) {
        self.edgeInsets = edgeInsets
    }
}

extension CodableEdgeInsets: CodableAnyWrapper {
    var object: NSCoding {
        return NSValue(edgeInsets: edgeInsets)
    }
    
    init(_ object: Any) throws {
        guard let value = (object as? NSValue) else {
            throw DecodingError.typeMismatch(NSFont.self, DecodingError.Context(codingPath: [], debugDescription: "expected NSValue but got \(type(of: object))"))
        }
        self.init(value.edgeInsetsValue)
    }
}

extension NSEdgeInsets {
    var codableEdgeInsets: CodableEdgeInsets {
        return CodableEdgeInsets(self)
    }
}

//-------------------------

struct CodableAttributedString {
    let attributedString: NSAttributedString
    init(_ attributedString: NSAttributedString) {
        self.attributedString = attributedString
    }
}

extension CodableAttributedString: CodableAnyWrapper {
    var object: NSCoding {
        return attributedString
    }
    
    init(_ object: Any) throws {
        guard let attributedString = object as? NSAttributedString else {
            throw DecodingError.typeMismatch(NSAttributedString.self, DecodingError.Context(codingPath: [], debugDescription: "expected attributed string but got \(type(of: object))"))
        }
        self.init(attributedString)
    }
}

extension NSAttributedString {
    var codableAttributedString: CodableAttributedString {
        return CodableAttributedString(self)
    }
}

//-------------------------

struct CodablePrintInfo {
    let printInfo: NSPrintInfo
    init(_ info: NSPrintInfo) {
        self.printInfo = info
    }
}

extension CodablePrintInfo: CodableAnyWrapper {
    var object: NSCoding {
        return printInfo
    }
    
    init(_ object: Any) throws {
        guard let font = object as? NSPrintInfo else {
            throw DecodingError.typeMismatch(NSPrintInfo.self, DecodingError.Context(codingPath: [], debugDescription: "expected print info but got \(type(of: object))"))
        }
        self.init(font)
    }
}

extension NSPrintInfo {
    var codablePrintInfo: CodablePrintInfo {
        return CodablePrintInfo(self)
    }
}
//MARK: - Extension of Swift library structure types

/**
 Allow the encoding of Any Hashable wrapper type
 */
extension AnyHashable: Codable {
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: String.self)
        let data = try values.decode(Data.self, forKey: "data")
        if let object = try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(data) as? AnyHashable {
//        (with: data) as? AnyHashable {
            self.init(object)
        } else {
            throw DecodingError.dataCorruptedError(forKey: "data", in: values, debugDescription: "cannot decode data into Hashable")        }
    }
    public func encode(to encoder: Encoder) throws {
        if self is NSCoding {
            let data = try? NSKeyedArchiver.archivedData(withRootObject: self, requiringSecureCoding: false)
//            (withRootObject: self)
            var container = encoder.container(keyedBy: String.self)
            try container.encode(data, forKey: "data")
        } else {
            throw EncodingError.invalidValue(self, EncodingError.Context(codingPath: [], debugDescription: "unable to encode \(type(of: self))"))
        }
    }
}

