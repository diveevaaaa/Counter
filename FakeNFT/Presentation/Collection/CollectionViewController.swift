import UIKit

final class CollectionViewController: UIViewController {
    private let viewModel: CollectionViewModel
    private let collectionView: UICollectionView
    private let layout = UICollectionViewFlowLayout()
    private let loader = UIActivityIndicatorView(style: .large)
    private let sizingHeader = CollectionHeaderView(frame: .zero)
    private var isOpeningAuthor = false

    init(viewModel: CollectionViewModel) {
        self.viewModel = viewModel
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppColor.background
        navigationItem.title = viewModel.title
        navigationItem.largeTitleDisplayMode = .never

        layout.minimumInteritemSpacing = 9
        layout.minimumLineSpacing = 28
        layout.sectionInset = UIEdgeInsets(top: 20, left: 16, bottom: 20, right: 16)

        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = AppColor.background
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(NFTCell.self, forCellWithReuseIdentifier: NFTCell.reuseIdentifier)
        collectionView.register(
            CollectionHeaderView.self,
            forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
            withReuseIdentifier: CollectionHeaderView.reuseIdentifier
        )
        view.addSubview(collectionView)

        loader.translatesAutoresizingMaskIntoConstraints = false
        loader.hidesWhenStopped = true
        view.addSubview(loader)

        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            loader.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        viewModel.onChange = { [weak self] in
            self?.render()
        }
        viewModel.onError = { [weak self] message, retry in
            self?.showError(message, retry: retry)
        }
        viewModel.load()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        isOpeningAuthor = false
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = collectionView.bounds.width
        guard width > 0 else { return }
        let headerHeight = sizingHeader.fittingHeight(
            for: width,
            title: viewModel.title,
            author: viewModel.authorTitle,
            description: viewModel.descriptionText
        )
        if layout.headerReferenceSize.height != headerHeight || layout.headerReferenceSize.width != width {
            layout.headerReferenceSize = CGSize(width: width, height: headerHeight)
        }
        let itemWidth = floor((width - 16 * 2 - 9 * 2) / 3)
        let itemHeight = itemWidth + 80
        let itemSize = CGSize(width: itemWidth, height: itemHeight)
        if layout.itemSize != itemSize {
            layout.itemSize = itemSize
        }
    }

    private func render() {
        collectionView.reloadData()
        collectionView.isUserInteractionEnabled = !viewModel.isLoading
        if viewModel.isLoading {
            loader.startAnimating()
        } else {
            loader.stopAnimating()
        }
    }

    private func showError(_ message: String, retry: CollectionRetry) {
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(title: message, message: nil, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Повторить", style: .default) { [weak self] _ in
            self?.perform(retry)
        })
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        present(alert, animated: true)
    }

    private func perform(_ retry: CollectionRetry) {
        switch retry {
        case .loadCollection:
            viewModel.load()
        case .saveLike(let id):
            viewModel.toggleLike(id: id)
        case .saveCart(let id):
            viewModel.toggleCart(id: id)
        }
    }

    private func openAuthor() {
        guard !isOpeningAuthor, let url = viewModel.authorURL else { return }
        guard navigationController?.topViewController === self else { return }
        isOpeningAuthor = true
        navigationController?.pushViewController(AuthorWebViewController(url: url), animated: true)
    }
}

extension CollectionViewController: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        viewModel.items.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: NFTCell.reuseIdentifier,
            for: indexPath
        ) as? NFTCell else {
            return UICollectionViewCell()
        }
        let model = viewModel.items[indexPath.item]
        cell.configure(model)
        cell.onLike = { [weak self] in
            self?.viewModel.toggleLike(id: model.id)
        }
        cell.onCart = { [weak self] in
            self?.viewModel.toggleCart(id: model.id)
        }
        return cell
    }

    func collectionView(
        _ collectionView: UICollectionView,
        viewForSupplementaryElementOfKind kind: String,
        at indexPath: IndexPath
    ) -> UICollectionReusableView {
        guard let header = collectionView.dequeueReusableSupplementaryView(
            ofKind: kind,
            withReuseIdentifier: CollectionHeaderView.reuseIdentifier,
            for: indexPath
        ) as? CollectionHeaderView else {
            return UICollectionReusableView()
        }
        header.configure(
            title: viewModel.title,
            author: viewModel.authorTitle,
            description: viewModel.descriptionText,
            coverURL: viewModel.coverURL
        )
        header.onAuthorTap = { [weak self] in
            self?.openAuthor()
        }
        return header
    }
}
