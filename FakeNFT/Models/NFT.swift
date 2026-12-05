import Foundation

struct NFT: Decodable {
    let id: String
    let name: String
    let images: [String]
    let rating: Int
    let price: Double

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case images
        case rating
        case price
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let stringID = try? container.decode(String.self, forKey: .id) {
            id = stringID
        } else {
            id = String(try container.decode(Int.self, forKey: .id))
        }
        name = try container.decode(String.self, forKey: .name)
        images = Self.decodeImages(container)
        rating = Self.decodeRating(container)
        price = Self.decodePrice(container)
    }

    private static func decodeImages(_ container: KeyedDecodingContainer<CodingKeys>) -> [String] {
        if let values = try? container.decode([String].self, forKey: .images) {
            return values
        }
        if let value = try? container.decode(String.self, forKey: .images) {
            return [value]
        }
        return []
    }

    private static func decodeRating(_ container: KeyedDecodingContainer<CodingKeys>) -> Int {
        if let value = try? container.decode(Int.self, forKey: .rating) {
            return value
        }
        if let value = try? container.decode(Double.self, forKey: .rating) {
            return Int(value)
        }
        return 0
    }

    private static func decodePrice(_ container: KeyedDecodingContainer<CodingKeys>) -> Double {
        if let value = try? container.decode(Double.self, forKey: .price) {
            return value
        }
        if let value = try? container.decode(String.self, forKey: .price), let number = Double(value) {
            return number
        }
        return 0
    }
}
