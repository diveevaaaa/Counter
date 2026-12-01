import UIKit

final class CollectionViewController: UIViewController {
    private let viewModel: CollectionViewModel
    private let collectionView: UICollectionView
    private let layout = UICollectionViewFlowLayout()
    private let loader = UIActivityIndicatorView(style: .large)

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
        view.backgroundColor = .white
        navigationItem.title = viewModel.title
        navigationItem.largeTitleDisplayMode = .never

        layout.minimumInteritemSpacing = 9
        layout.minimumLineSpacing = 28
        layout.sectionInset = UIEdgeInsets(top: 20, left: 16, bottom: 20, right: 16)

        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.backgroundColor = .white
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
        viewModel.load()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = collectionView.bounds.width
        guard width > 0 else { return }
        let headerHeight = Self.headerHeight(width: width, viewModel: viewModel)
        if layout.headerReferenceSize.height != headerHeight || layout.headerReferenceSize.width != width {
            layout.headerReferenceSize = CGSize(width: width, height: headerHeight)
        }
        let itemWidth = floor((width - 16 * 2 - 9 * 2) / 3)
        let itemHeight = itemWidth + 72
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

    private func openAuthor() {
        guard let url = viewModel.authorURL else { return }
        navigationController?.pushViewController(AuthorWebViewController(url: url), animated: true)
    }

    private static func headerHeight(width: CGFloat, viewModel: CollectionViewModel) -> CGFloat {
        let textWidth = width - 32
        let nameHeight = (viewModel.title as NSString).boundingRect(
            with: CGSize(width: textWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin],
            attributes: [.font: UIFont.systemFont(ofSize: 22, weight: .bold)],
            context: nil
        ).height
        let descriptionHeight = (viewModel.descriptionText as NSString).boundingRect(
            with: CGSize(width: textWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin],
            attributes: [.font: UIFont.systemFont(ofSize: 13)],
            context: nil
        ).height
        return 250 + 16 + ceil(nameHeight) + 8 + 22 + 8 + ceil(descriptionHeight) + 16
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
        cell.configure(viewModel.items[indexPath.item])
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
