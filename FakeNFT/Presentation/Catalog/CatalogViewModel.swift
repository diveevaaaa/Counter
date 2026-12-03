import Foundation

enum CatalogSort: String {
    case name
    case nftCount
}

struct CatalogCellModel {
    let title: String
    let countText: String
    let coverURL: URL?
}

final class CatalogViewModel {
    var onChange: (() -> Void)?
    var onError: ((String) -> Void)?

    private(set) var cells: [CatalogCellModel] = []
    private(set) var isLoading = false
    private(set) var showsEmptyState = false

    private let client: NetworkClient
    private let sortKey = "FakeNFT.catalog.sort"
    private var collections: [NFTCollection] = []
    private var visibleCollections: [NFTCollection] = []
    private var sort: CatalogSort
    private var loadGeneration = 0
    private var sortGeneration = 0
    private let sortQueue = DispatchQueue(label: "ru.practicum.FakeNFT.catalog-sort", qos: .userInitiated)

    init(client: NetworkClient = NetworkClient()) {
        self.client = client
        if let stored = UserDefaults.standard.string(forKey: sortKey),
           let sort = CatalogSort(rawValue: stored) {
            self.sort = sort
        } else {
            self.sort = .name
        }
    }

    func load() {
        loadGeneration += 1
        sortGeneration += 1
        let generation = loadGeneration
        isLoading = true
        showsEmptyState = false
        onChange?()
        client.fetchCollections { [weak self] result in
            guard let self, generation == self.loadGeneration else { return }
            self.isLoading = false
            switch result {
            case .success(let collections):
                self.collections = collections
                self.applySort()
            case .failure:
                self.cells = []
                self.visibleCollections = []
                self.showsEmptyState = false
                self.onChange?()
                self.onError?("Не удалось загрузить данные")
            }
        }
    }

    func collection(at index: Int) -> NFTCollection? {
        guard visibleCollections.indices.contains(index) else { return nil }
        return visibleCollections[index]
    }

    func sort(by sort: CatalogSort) {
        self.sort = sort
        UserDefaults.standard.set(sort.rawValue, forKey: sortKey)
        applySort()
    }

    private func applySort() {
        sortGeneration += 1
        let generation = sortGeneration
        let source = collections
        let mode = sort
        sortQueue.async { [weak self] in
            let sorted: [NFTCollection]
            switch mode {
            case .name:
                sorted = source.sorted {
                    $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
                }
            case .nftCount:
                sorted = source.sorted { $0.nfts.count > $1.nfts.count }
            }
            let cells = sorted.map { collection in
                CatalogCellModel(
                    title: collection.name,
                    countText: "\(collection.nfts.count) NFT",
                    coverURL: URL(string: collection.cover)
                )
            }
            DispatchQueue.main.async {
                guard let self, generation == self.sortGeneration else { return }
                self.visibleCollections = sorted
                self.cells = cells
                self.showsEmptyState = cells.isEmpty
                self.onChange?()
            }
        }
    }
}
