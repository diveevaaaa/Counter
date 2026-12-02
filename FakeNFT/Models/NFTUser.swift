import Foundation

struct NFTUser: Decodable {
    let name: String
    let website: String

    private enum CodingKeys: String, CodingKey {
        case name
        case website
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        website = try container.decodeIfPresent(String.self, forKey: .website) ?? ""
    }
}
