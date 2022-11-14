//: Playground - noun: a place where people can play

import Cocoa

var str = "Hello, playground"

let data = "123457654321"
let count = data.count

// given xxxxxyyyyyyyy test is positive when xxxxx xor (yyyyyyyy + xxxxx) == (tag + xxxxx)
//guard  let index = Int(data.substring(to: data.index(data.startIndex, offsetBy:5))),
//    let calc = Int(data.substring(from: data.index(data.startIndex, offsetBy: 5))) else {
//        throw(NSError(domain: "test", code: 0, userInfo: nil))
//}
//
//print("\(index) + \(calc)")

guard let index2 = Int(data[..<data.index(data.startIndex, offsetBy:5)]),
    let calc2 = Int(data[data.index(data.startIndex, offsetBy:5)...]) else {
        throw(NSError(domain: "test", code: 0, userInfo: nil))
}

print("\(index2) + \(calc2)")

//struct TabViewItem {
//    var identifier: Any?
//}
//
//let tabViewItems = [TabViewItem(identifier: "A"),
//                    TabViewItem(identifier: "B")]
//
//let identifier = "C"
//
//let x = (0..<tabViewItems.count).first {
//    (tabViewItems[$0].identifier as? String) == identifier
//    } ?? 0
//
//"È".lowercased()
//
//let defaultPrefs: String = {
//    let a = [010,
//             018,
//             012,
//             1178]
//    let formatter = NumberFormatter()
//    formatter.paddingCharacter = "0"
//    formatter.formatWidth = 3
//    return a.enumerated().map({ (index: Int, element: Int) -> String in
//        if index == 3 {
//            formatter.formatWidth = 4
//        }
//        return formatter.string(from: NSNumber(value: element)) ?? ""
//    }).joined(separator: "-")
//}()
//
//let f = NumberFormatter()
//f.formatWidth = 3
//f.paddingCharacter = "0"
//let ss = f.string(from: 0101)
//let s = NumberFormatter.localizedString(from: 010, number: .none)
//
//class Doer: NSObject {
//    let doit: (String) -> ()
//
//    init(_ toDo: @escaping (String) -> ()) {
//        doit = toDo
//    }
//
//    func letsDoIt(_ string: String) {
//        doit(string)
//    }
//
//    deinit {
//        print("doer gone")
//    }
//
//}
//
//class Caller: NSObject {
//    var doer: Doer?
//
//    var some: Int? {
//        willSet {
//            doer?.letsDoIt("old")
//        }
//        didSet {
//            if let _ = some {
//                doer = Doer { [weak self] string in
//                    self?.doThis(string)
//                }
//            } else {
//                doer = nil
//            }
//            doer?.letsDoIt("new")
//        }
//    }
//
//    func doThis(_ string: String) {
//        print("\(string) \(some)")
//    }
//
//    deinit {
//        print("caller gone")
//    }
//
//}
//
//var caller: Caller? = Caller()
//
//caller?.some = 2
//caller?.some = 4
////caller?.some = nil
//
//caller = nil

//class Cool {
//
//    var cool = 0
//    
//    func cool(with cool: Int) -> Int {
//        self.cool += cool
//        return self.cool
//    }
//
//    func cool(with cool: String) -> Int {
//        self.cool += Int(cool) ?? 0
//        return self.cool
//    }
//
//}
//
//let cool = Cool()
//
//cool.cool(with: 3)
//
//cool.cool(with: "8")
//
//let id = Locale.current.identifier
//
//let b = id.hasPrefix("en")


//enum LayoutStyle {
//    case free
//    case grid
//    case ordered(String)
//    
//}
//
//extension LayoutStyle: Hashable {
//    
//    init(_ style: Int, key: String? = nil) {
//        switch style {
//        case 0:
//            self = .free
//        case 1:
//            self = .grid
//        case 2:
//            self = .ordered(key ?? "")
//        default:
//            self = .free
//        }
//    }
//    
//    var integerRepresentation: Int {
//        switch self {
//        case .free:
//            return 0
//        case .grid:
//            return 1
//        case .ordered:
//            return 2
//        }
//    }
//    
//    static func ==(lhs: LayoutStyle, rhs: LayoutStyle) -> Bool {
//        return (lhs.integerRepresentation == rhs.integerRepresentation)
//    }
//    
//    var hashValue: Int {
//        return integerRepresentation.hashValue
//    }
//    
//    var key: String? {
//        if case let .ordered(key) = self {
//            return key
//        }
//        return nil
//    }
//    
//}
//
//let style = LayoutStyle(1, key: "name")
//
//if case let .ordered(key) = style {
//    
//    print(key)
//}
//
//print(style.key ?? "Not ordered")

//var ballSize: NSSize = NSZeroSize {
//    willSet {
//        print(newValue)
//    }
//    didSet {
//        print(oldValue)
//        ballSize = NSMakeSize(ballSize.width / 2, ballSize.height * 2)
//    }
//}
//
//ballSize = NSMakeSize(50, 100)
//
//print(ballSize)
//
//func isDouble(_ value: Any) -> Bool {
//    if let _ = (value as AnyObject).doubleValue {
//        return true
//    }
//    return false
//}
//
//var newName = ".hidden"
//if newName.hasPrefix(".") {
//    newName.remove(at: newName.startIndex)
//}
//
//print(newName)
//
//enum Test {
//    case testone
//    case testolina
//}
//
//let t = Test.testone
//
//print(t)
//
//let p = NSCollectionViewDropOperation.on
//
//print(p == .before ? "before" : "on")
//
//extension Collection where Indices.Iterator.Element == Index {
//    public func validIndex(_ index: Index) -> Bool {
//        return indices.contains { return $0 == index }
//    }
//}
//
//let array = ["cool", "bad"]
//
//let controller = NSArrayController(content: array)
//
//let index = 1
//if array.validIndex(index) {
//    print(array[index])
//}
//
//let rect = NSMakeRect(0, 0, 100, 235)
//
//let point = NSMakePoint(759, 1524)
//
//let remainderX = point.x.truncatingRemainder(dividingBy: rect.width)
//let remainderY = point.y.truncatingRemainder(dividingBy: rect.height)
//let nearestX = point.x - point.x.truncatingRemainder(dividingBy: rect.width)
//let nearestY = point.y - point.y.truncatingRemainder(dividingBy: rect.height)
//
//let x = remainderX < (rect.width / 2) ? point.x - remainderX : point.x + (rect.width - remainderX)
//let y = remainderY < (rect.height / 2) ? point.y - remainderY : point.y + (rect.width - remainderY)
//
//let classy: NSObject? = Date() as NSObject?
//let some = classy //Date() as NSObject
//
//let boo = (classy === some)
//
//var set: Set<AnyHashable> = ["this", "that", "this"]
//
//
//// ----------
//
//protocol CoolProtocol {
//    var coolness: Int { get set }
//}
//
//protocol CoolClassProtocol: class, CoolProtocol {
//    var coolness: Int { get set }
//}
//
//class Cool: NSObject, CoolClassProtocol {
//    var coolness = 1
//   
//    public func howCool() -> String {
//        return (0..<coolness).reduce("") {
//            return "\($0.0)😎"
//        }   //"😎"
//    }
//    
//}
//
//
//func incrementCoolness(_ cool: CoolClassProtocol) {
//    cool.coolness += 1
//}
//
//var cool = Cool()
//
//incrementCoolness(cool)
//incrementCoolness(cool)
//incrementCoolness(cool)
//
//print(cool.howCool())
//
////var cool: String? = nil {
////    didSet {
////        if cool != "cool" {
////           cool = "not cool"
////        }
////    }
////}
////
////cool = "cools"
//
//let localeIdentifier = Locale.canonicalIdentifier(from: Bundle.main.preferredLocalizations.first ?? "en")
//let localeName = Locale(identifier: localeIdentifier).localizedString(forIdentifier: "it")
//
//print(Locale.preferredLanguages)
//
//let range = NSRange(location: 0, length: 10) //0..<10
//
//let htmlSource = "Questions? Corrections? <a href=\"https://twitter.com/NSHipster\">@NSHipster</a> or <a href=\"https://github.com/NSHipster/articles\">on GitHub</a>."
//
//let linkRegexPattern = "<a\\s+[^>]*href=\"([^\"]*)\"[^>]*>"
//let linkRegex = try! NSRegularExpression(pattern: linkRegexPattern,
//                                         options: .caseInsensitive)
//let matches = linkRegex.matches(in: htmlSource,
//                                range: NSMakeRange(0, htmlSource.characters.count))
//
//let links = matches.map { result -> String in
//    let hrefRange = result.rangeAt(1)
//    let start = htmlSource.characters.index(htmlSource.characters.startIndex, offsetBy: hrefRange.location) //String.UTF16Index(hrefRange.location)
//    let end = htmlSource.characters.index(start, offsetBy: hrefRange.length) //String.UTF16Index(hrefRange.location + hrefRange.length)
//    
//    return  htmlSource.substring(with: start..<end) //String(htmlSource.utf16[start..<end])!
//}
//print(links)
//
//// MARK: CharacterView extension
//
//extension String.CharacterView {
//    
//    var range: Range<Index> {
//        let start = startIndex
//        let end = index(start, offsetBy: count)
//        return start..<end
//    }
//    
//}
//
//extension String.UTF16View {
//    
//    func nsRange(from range: Range<Index>) -> NSRange {
//        let location = indices.distance(from: startIndex, to: range.lowerBound) as Int
//        let length = indices.distance(from: range.lowerBound, to: range.upperBound) as Int
//        return NSMakeRange(location, length)
//    }
//    
//}
//
//extension String {
//    
//    var range: Range<Index> {
//        return characters.range
//    }
//    
//    func nsRange(from range: Range<Index>) -> NSRange {
//        let start = range.lowerBound.samePosition(in: utf16)
//        let end = range.upperBound.samePosition(in: utf16)
//        return utf16.nsRange(from: start..<end)
//    }
//    
//    func range(from nsRange: NSRange) -> Range<Index>? {
//        guard let range = nsRange.toRange() else { return nil }
//        
//        if let start = UTF16Index(range.lowerBound).samePosition(in: self),
//            let end = UTF16Index(range.upperBound).samePosition(in: self) {
//                return start..<end
//        }
//        
//        return nil
//    }
//    
//    func substring(with nsRange: NSRange) -> String? {
//        if let range = range(from: nsRange) {
//            return substring(with: range)
//        }
//        return nil
//    }
//    
//}
//
//let howcool = "cool 😋 😎 😅 😬"
//if let r = howcool.range(of: " 😎 ") {
//    let NSr = howcool.nsRange(from: r)
//    
//    print("\(NSr.location) - \(NSr.length)")
//    
//}
//
//let data = "<English>\ndata\n</English>\n"
//print(data)
//let language = "English"
//
//// build a regex pattern to find version data in the required language
//let pattern = String(format: "^<%@>(.*)^</%@>", language, language)
//
//// build a regex
//let regex = try! NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators, .anchorsMatchLines])
//
//// get the localized version data
//if let match = regex.firstMatch(in: data, options: [], range: data.nsRange(from: data.range)),
//    match.numberOfRanges > 0 {
//    // get the localized version data pertaining to our app into a string
//    print(data.substring(with: match.rangeAt(1))!)
//}
//
//class CollectionView {
//    
//    struct LayoutStyle: Equatable, Hashable {
//        var style: String
//        
//        public static let free = "FreeStyle"
//        public static let grid = "GridStyle"
//        public static let ordered = "Ordered"
//        
//        //        extension CollectionView.LayoutStyle: Hashable {
//        var hashValue: Int {
//            return style.hashValue
//        }
//        //        }
//        
//        //        extension CollectionView.LayoutStyle: Equatable {
//        static func ==(lhs: CollectionView.LayoutStyle, rhs: CollectionView.LayoutStyle) -> Bool {
//            return (lhs.style == rhs.style)
//        }
//        //        }
//        
//    }
//    
//    var style: LayoutStyle?
//    var layouts = [LayoutStyle: NSCollectionViewLayout]()
//    
//}
//
//let bool = false
//var test = true ? !bool : bool


//print(cool)

//extension Cool: CoolClassProtocol {
//}
//
////print(Cool.howCool())
//
//let uttype = String(kUTTypeBMP)
//
//func incrementCool(_ cool: CoolClassProtocol) {
//    cool.coolness += 1
//}
//
//func printCool(_ cool:Cool) {
//    for s in repeatElement(Cool.howCool(), count: cool.coolness) {
//        print(s)
//    }
//}
//
//let cool = Cool()
//print(type(of: cool))
//
//incrementCool(cool)
//
//incrementCool(cool)
//
//printCool(cool)
//
//let c: CoolClassProtocol = cool
//
//c.coolness = 5

//______________________

//func applicationSupportUrl() -> URL {
//    // assume this will never fail
//    return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).last!
//}
//
//let hfDataFile = applicationSupportUrl().appendingPathComponent("Altomac").appendingPathComponent("Hide Folders").appendingPathComponent("Application Settings")
//
//enum BoolError: Error {
//    case noBool
//}
//
//func throwingBooler(bool: Any) throws -> Bool {
//    
//    if let bool = bool as? Bool {
//        return bool
//    }
//    
//    throw BoolError.noBool
//    
//}
//
//do {
//    let res = try throwingBooler(bool: "")
//} catch let error as BoolError {
//    switch error {
//    case .noBool:
//        print("not a bool")
//    }
//}
//
//class ThrowingBall: NSObject {
//    var ball = "🏈"
//}
//
//extension ThrowingBall {
//    convenience init(ball: Any) throws {
//        try type(of: self).throwingBaller(bool: ball)
//        self.init()
//    }
//    
//    class func throwingBaller(bool: Any) throws -> Bool {
//        
//        if let bool = bool as? Bool {
//            return bool
//        }
//        
//        throw BoolError.noBool
//        
//    }
//
//}
//
//class BasketBall: ThrowingBall {
//    
//}
//
//extension BasketBall {
//    convenience init(ball: Any) throws {
//        try type(of: self).throwingBaller(bool: ball)
//        self.init()
//        if ball as! Bool {
//            self.ball = "🏀"
//        }
//    }
//}
//
//do {
//    let ball = try BasketBall(ball: false)
//    print(ball.ball)
//} catch let error as BoolError {
//    switch error {
//    case .noBool:
//        print("not a ball")
//    }
//}
//
//var path = "Mammooth:Users:erne:My Box:"
//var ranges = [Range<String.Index>]() // = []
//
//var slash = path.range(of: "/", options: .literal, range: path.startIndex..<path.endIndex, locale: nil)
//while let range = slash {
//    ranges.append(range)
//    slash = path.range(of: "/", options: .literal, range: range.upperBound..<path.endIndex, locale: nil)
//}
//
//path = path.replacingOccurrences(of: ":", with: "/")
//for range in ranges {
//    path = path.replacingCharacters(in: range, with: ":")
//}
//
//if let index = path.range(of: "Users:")?.lowerBound {
//    path = path.substring(from: index)
//    path = "/\(path.substring(from: index))"
//}
//
//var x = 0
//
//func something(ctxt: UnsafeMutableRawPointer?) {
//    if let ctxt = ctxt {
//        switch ctxt {
//        case UnsafeMutableRawPointer(&x):
//            print(ctxt as Any)
//        default:
//            break
//        }
//    }
////    if ctxt == &x {
////        print(ctxt as Any)
////    }
//}
//
//something(ctxt: &x)
//
//"/Users/erne/My Box/Cocoa box/CocoaSlideCollectionUsingNSCollectionViewonOSX10.11/LICEN:SE.txt"
//
//let url = URL(fileURLWithPath: path, isDirectory: false).appendingPathComponent("Cool Runnings Software Home c#0")
//url.path
//url.pathComponents

//__________________


//let serial = "0100180121178" //"1234567891012"
//let tag = 80121537
////let startIndex = serial.index(serial.startIndex, offsetBy: 3)
////let xxx = serial.substring(to: startIndex)
//
//let startIndex = serial.startIndex
//var formattedSerial = serial.substring(to: serial.index(startIndex, offsetBy: 3))
//let limit = 3
//for i in 1 ..< limit {
//    let idx = serial.index(startIndex, offsetBy: i*3)
//    let endIdx = serial.index(idx, offsetBy: 3)
//    formattedSerial += "-\(serial.substring(with: Range<String.Index>(idx ..< endIdx)))"
//}
//// last bit will have 4 digits
//let idx = serial.index(startIndex, offsetBy: limit * 3)
////    var i = 0
////    for i = 1; i < 3; i += 1 {
////        let idx = startIndex.advancedBy(i*3)
////        let endIdx = idx.advancedBy(3)
////        formattedSerial += "-\(serial.substringWithRange(Range<String.Index>(start: idx, end: endIdx)))"
////    }
////    // last bit will have 4 digits
////    let idx = startIndex.advancedBy(i*3)
//let endIdx = serial.index(idx, offsetBy: 4)
//formattedSerial += "-\(serial.substring(with: Range<String.Index>(idx ..< endIdx)))"
//
//func getConvertedData(_ data: String, tag: Int) -> Bool {
//    
//    if data.characters.count != 13 {
//        return false
//    }
//    
//    guard  let index = Int(data.substring(to: data.index(data.startIndex, offsetBy:5))),
//        let calc = Int(data.substring(from: data.index(data.startIndex, offsetBy: 5))) else {
//            return false
//    }
//
//    return index ^ (calc + index) == (tag + index)
//    
//}
//
//let ok = getConvertedData(serial, tag: tag)




