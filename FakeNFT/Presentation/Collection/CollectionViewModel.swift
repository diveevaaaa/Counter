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
    private(set) var authorURL: URL?
    private(set) var authorTitle = ""

    private(set) var items: [NFTCellModel] = []
    private(set) var isLoading = false

    private let client: NetworkClient
    private let nftIDs: [String]
    private let authorID: String
    private var loadGeneration = 0

    init(collection: NFTCollection, client: NetworkClient = NetworkClient()) {
        self.client = client
        title = collection.name
        descriptionText = collection.description
        coverURL = URL(string: collection.cover)
        authorURL = Self.absoluteWebURL(collection.website)
        authorID = collection.author
        nftIDs = collection.nfts
    }

    func load() {
        loadGeneration += 1
        let generation = loadGeneration
        isLoading = true
        onChange?()

        let group = DispatchGroup()
        var loadedNFTs: [NFT] = []
        var nftError: Error?
        var loadedName: String?
        var loadedUserWebsite: String?

        group.enter()
        client.fetchNFTs(ids: nftIDs) { result in
            switch result {
            case .success(let nfts):
                loadedNFTs = nfts
            case .failure(let error):
                nftError = error
            }
            group.leave()
        }

        group.enter()
        client.fetchUser(id: authorID) { result in
            if case .success(let user) = result {
                loadedName = user.name
                loadedUserWebsite = user.website
            }
            group.leave()
        }

        group.notify(queue: .main) { [weak self] in
            guard let self, generation == self.loadGeneration else { return }
            self.isLoading = false
            if let loadedName, !loadedName.isEmpty {
                self.authorTitle = loadedName
            }
            if self.authorURL == nil, let loadedUserWebsite {
                self.authorURL = Self.absoluteWebURL(loadedUserWebsite)
            }
            if nftError != nil {
                self.items = []
                self.onChange?()
                self.onError?("Не удалось загрузить данные")
                return
            }
            self.items = loadedNFTs.map { nft in
                NFTCellModel(
                    name: nft.name,
                    priceText: Self.priceText(nft.price),
                    rating: min(max(nft.rating, 0), 5),
                    imageURL: nft.images.first.flatMap(URL.init(string:))
                )
            }
            self.onChange?()
        }
    }

    private static func absoluteWebURL(_ string: String) -> URL? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil else {
            return nil
        }
        return url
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
