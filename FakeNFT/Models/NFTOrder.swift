import Foundation

struct NFTOrder: Decodable {
    let nfts: [String]

    private enum CodingKeys: String, CodingKey {
        case nfts
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let values = try? container.decode([String].self, forKey: .nfts) {
            nfts = values.filter { !$0.isEmpty }
        } else if let values = try? container.decode([Int].self, forKey: .nfts) {
            nfts = values.map(String.init)
        } else {
            nfts = []
        }
    }

    init(nfts: [String]) {
        self.nfts = nfts
    }
}

struct OrderUpdate: Encodable {
    let nfts: [String]
}
