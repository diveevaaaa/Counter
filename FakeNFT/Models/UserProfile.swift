import Foundation

struct UserProfile: Decodable {
    let name: String
    let avatar: String
    let description: String
    let website: String
    let likes: [String]

    init(name: String, avatar: String, description: String, website: String, likes: [String]) {
        self.name = name
        self.avatar = avatar
        self.description = description
        self.website = website
        self.likes = likes
    }

    private enum CodingKeys: String, CodingKey {
        case name
        case avatar
        case description
        case website
        case likes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        avatar = try container.decodeIfPresent(String.self, forKey: .avatar) ?? ""
        description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
        website = try container.decodeIfPresent(String.self, forKey: .website) ?? ""
        likes = Self.identifiers(container, key: .likes)
    }

    private static func identifiers(
        _ container: KeyedDecodingContainer<CodingKeys>,
        key: CodingKeys
    ) -> [String] {
        if let values = try? container.decode([String].self, forKey: key) {
            return values.filter { !$0.isEmpty }
        }
        if let values = try? container.decode([Int].self, forKey: key) {
            return values.map(String.init)
        }
        if let value = try? container.decode(String.self, forKey: key) {
            return value
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }
        return []
    }
}

struct ProfileUpdate: Encodable {
    let name: String
    let avatar: String
    let description: String
    let website: String
    let likes: [String]
}
