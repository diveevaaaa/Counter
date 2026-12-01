import Foundation

struct NFTCellModel {
    let name: String
    let priceText: String
    let rating: Int
    let imageURL: URL?
}

final class CollectionViewModel {
    var onChange: (() -> Void)?
    var onError: ((String) -> Void)?

    let title: String
    let descriptionText: String
    let coverURL: URL?
    let authorURL: URL?
    let authorTitle: String

    private(set) var items: [NFTCellModel] = []
    private(set) var isLoading = false

    private let client: NetworkClient
    private let nftIDs: [String]
    private var loadGeneration = 0

    init(collection: NFTCollection, client: NetworkClient = NetworkClient()) {
        self.client = client
        title = collection.name
        descriptionText = collection.description
        coverURL = URL(string: collection.cover)
        authorURL = URL(string: collection.author)
        authorTitle = authorURL?.host?.replacingOccurrences(of: "www.", with: "") ?? collection.author
        nftIDs = collection.nfts
    }

    func load() {
        loadGeneration += 1
        let generation = loadGeneration
        isLoading = true
        onChange?()
        client.fetchNFTs(ids: nftIDs) { [weak self] result in
            guard let self, generation == self.loadGeneration else { return }
            self.isLoading = false
            switch result {
            case .success(let nfts):
                self.items = nfts.map { nft in
                    NFTCellModel(
                        name: nft.name,
                        priceText: Self.priceText(nft.price),
                        rating: min(max(nft.rating, 0), 5),
                        imageURL: nft.images.first.flatMap(URL.init(string:))
                    )
                }
                self.onChange?()
            case .failure:
                self.items = []
                self.onChange?()
                self.onError?("Не удалось загрузить данные")
            }
        }
    }

    private static func priceText(_ price: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        formatter.locale = Locale(identifier: "ru_RU")
        let number = formatter.string(from: NSNumber(value: price)) ?? String(price)
        return "\(number) ETH"
    }
}
