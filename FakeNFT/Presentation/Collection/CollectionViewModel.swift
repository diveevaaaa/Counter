import Foundation

struct NFTCellModel {
    let id: String
    let name: String
    let priceText: String
    let rating: Int
    let imageURL: URL?
    let isLiked: Bool
    let isInCart: Bool
    let isSavingLike: Bool
    let isSavingCart: Bool
    let isLikeLocked: Bool
    let isCartLocked: Bool
}

enum CollectionRetry {
    case loadCollection
    case saveLike(String)
    case saveCart(String)
}

final class CollectionViewModel {
    var onChange: (() -> Void)?
    var onError: ((String, CollectionRetry) -> Void)?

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
    private var nfts: [NFT] = []
    private var profile: UserProfile?
    private var likedIDs: Set<String> = []
    private var cartNFTs: [String] = []
    private var didLoadOrder = false
    private var loadGeneration = 0
    private var publishGeneration = 0
    private var savingLikeID: String?
    private var savingCartID: String?
    private let modelQueue = DispatchQueue(label: "ru.practicum.FakeNFT.collection-models", qos: .userInitiated)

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
        savingLikeID = nil
        savingCartID = nil
        isLoading = true
        onChange?()

        client.fetchNFTs(ids: nftIDs) { [weak self] result in
            guard let self, generation == self.loadGeneration else { return }
            self.isLoading = false
            switch result {
            case .success(let nfts):
                self.nfts = nfts
                self.publish()
            case .failure:
                self.nfts = []
                self.publish()
                self.onError?("Не удалось загрузить данные", .loadCollection)
            }
        }

        client.fetchUser(id: authorID) { [weak self] result in
            guard let self, generation == self.loadGeneration else { return }
            guard case .success(let user) = result else { return }
            if !user.name.isEmpty {
                self.authorTitle = user.name
            }
            if self.authorURL == nil {
                self.authorURL = Self.absoluteWebURL(user.website)
            }
            self.publish()
        }

        client.fetchProfile { [weak self] result in
            guard let self, generation == self.loadGeneration else { return }
            guard self.savingLikeID == nil else { return }
            guard case .success(let profile) = result else { return }
            self.profile = profile
            self.likedIDs = Set(profile.likes)
            self.publish()
        }

        client.fetchOrder { [weak self] result in
            guard let self, generation == self.loadGeneration else { return }
            guard self.savingCartID == nil else { return }
            guard case .success(let order) = result else { return }
            self.cartNFTs = order.nfts
            self.didLoadOrder = true
            self.publish()
        }
    }

    func toggleLike(id: String) {
        guard savingLikeID == nil else { return }
        if let profile {
            applyLike(id: id, profile: profile)
        } else {
            loadProfileThenLike(id)
        }
    }

    func toggleCart(id: String) {
        guard savingCartID == nil else { return }
        if didLoadOrder {
            applyCart(id: id)
        } else {
            loadOrderThenCart(id)
        }
    }

    func retry(_ action: CollectionRetry) {
        switch action {
        case .loadCollection:
            load()
        case .saveLike(let id):
            guard savingLikeID == nil else { return }
            loadProfileThenLike(id)
        case .saveCart(let id):
            guard savingCartID == nil else { return }
            loadOrderThenCart(id)
        }
    }

    private func loadProfileThenLike(_ id: String) {
        savingLikeID = id
        publish()
        let generation = loadGeneration
        client.fetchProfile { [weak self] result in
            guard let self, generation == self.loadGeneration else { return }
            switch result {
            case .success(let profile):
                self.profile = profile
                self.likedIDs = Set(profile.likes)
                self.applyLike(id: id, profile: profile)
            case .failure:
                self.savingLikeID = nil
                self.publish()
                self.onError?("Не удалось изменить избранное", .saveLike(id))
            }
        }
    }

    private func applyLike(id: String, profile: UserProfile) {
        var likes = profile.likes
        if let index = likes.firstIndex(of: id) {
            likes.remove(at: index)
        } else {
            likes.append(id)
        }
        let update = ProfileUpdate(
            name: profile.name,
            avatar: profile.avatar,
            description: profile.description,
            website: profile.website,
            likes: likes
        )
        savingLikeID = id
        publish()
        let generation = loadGeneration
        client.updateProfile(update) { [weak self] result in
            guard let self, generation == self.loadGeneration else { return }
            self.savingLikeID = nil
            switch result {
            case .success(let profile):
                self.profile = profile
                self.likedIDs = Set(profile.likes)
            case .failure:
                self.onError?("Не удалось изменить избранное", .saveLike(id))
            }
            self.publish()
        }
    }

    private func loadOrderThenCart(_ id: String) {
        savingCartID = id
        publish()
        let generation = loadGeneration
        client.fetchOrder { [weak self] result in
            guard let self, generation == self.loadGeneration else { return }
            switch result {
            case .success(let order):
                self.cartNFTs = order.nfts
                self.didLoadOrder = true
                self.applyCart(id: id)
            case .failure:
                self.savingCartID = nil
                self.publish()
                self.onError?("Не удалось изменить корзину", .saveCart(id))
            }
        }
    }

    private func applyCart(id: String) {
        var nfts = cartNFTs
        if let index = nfts.firstIndex(of: id) {
            nfts.remove(at: index)
        } else {
            nfts.append(id)
        }
        savingCartID = id
        publish()
        let generation = loadGeneration
        client.updateOrder(OrderUpdate(nfts: nfts)) { [weak self] result in
            guard let self, generation == self.loadGeneration else { return }
            self.savingCartID = nil
            switch result {
            case .success(let order):
                self.cartNFTs = order.nfts
                self.didLoadOrder = true
            case .failure:
                self.onError?("Не удалось изменить корзину", .saveCart(id))
            }
            self.publish()
        }
    }

    private func publish() {
        publishGeneration += 1
        let generation = publishGeneration
        let source = nfts
        let likes = likedIDs
        let cart = cartNFTs
        let savingLike = savingLikeID
        let savingCart = savingCartID
        modelQueue.async { [weak self] in
            let items = source.map { nft in
                NFTCellModel(
                    id: nft.id,
                    name: nft.name,
                    priceText: Self.priceText(nft.price),
                    rating: min(max(nft.rating, 0), 5),
                    imageURL: nft.images.first.flatMap(URL.init(string:)),
                    isLiked: likes.contains(nft.id),
                    isInCart: cart.contains(nft.id),
                    isSavingLike: savingLike == nft.id,
                    isSavingCart: savingCart == nft.id,
                    isLikeLocked: savingLike != nil,
                    isCartLocked: savingCart != nil
                )
            }
            DispatchQueue.main.async {
                guard let self, generation == self.publishGeneration else { return }
                self.items = items
                self.onChange?()
            }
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
