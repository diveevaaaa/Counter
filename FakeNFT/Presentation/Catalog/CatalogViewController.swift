import UIKit

final class CatalogViewController: UIViewController {
    private let viewModel: CatalogViewModel
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let loader = UIActivityIndicatorView(style: .large)
    private let refreshControl = UIRefreshControl()
    private let emptyLabel = UILabel()
    private var isOpeningCollection = false

    init(viewModel: CatalogViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = AppColor.background
        navigationItem.title = "Каталог"
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "arrow.up.arrow.down"),
            style: .plain,
            target: self,
            action: #selector(sortTapped)
        )
        navigationItem.rightBarButtonItem?.tintColor = AppColor.textPrimary
        navigationItem.rightBarButtonItem?.accessibilityLabel = "Сортировка"
        navigationController?.navigationBar.prefersLargeTitles = true

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = AppColor.background
        tableView.separatorStyle = .none
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 190
        tableView.contentInset.top = 8
        tableView.register(CatalogCell.self, forCellReuseIdentifier: CatalogCell.reuseIdentifier)
        refreshControl.addTarget(self, action: #selector(refresh), for: .valueChanged)
        tableView.refreshControl = refreshControl
        view.addSubview(tableView)

        loader.translatesAutoresizingMaskIntoConstraints = false
        loader.hidesWhenStopped = true
        view.addSubview(loader)

        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyLabel.text = "Коллекций пока нет"
        emptyLabel.font = .systemFont(ofSize: 17, weight: .regular)
        emptyLabel.textColor = AppColor.textPrimary
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.isHidden = true
        view.addSubview(emptyLabel)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            loader.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loader.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32),
            emptyLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        viewModel.onChange = { [weak self] in
            self?.render()
        }
        viewModel.onError = { [weak self] message in
            self?.showError(message)
        }
        viewModel.load()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        isOpeningCollection = false
    }

    private func render() {
        tableView.reloadData()
        emptyLabel.isHidden = !viewModel.showsEmptyState
        tableView.isUserInteractionEnabled = !viewModel.isLoading
        if viewModel.isLoading && !refreshControl.isRefreshing {
            loader.startAnimating()
        } else {
            loader.stopAnimating()
        }
        if !viewModel.isLoading {
            refreshControl.endRefreshing()
        }
    }

    private func showError(_ message: String) {
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(title: message, message: nil, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Повторить", style: .default) { [weak self] _ in
            self?.viewModel.load()
        })
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        present(alert, animated: true)
    }

    @objc private func sortTapped() {
        guard presentedViewController == nil else { return }
        let sheet = UIAlertController(title: "Сортировка", message: nil, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "По названию", style: .default) { [weak self] _ in
            self?.viewModel.sort(by: .name)
        })
        sheet.addAction(UIAlertAction(title: "По количеству NFT", style: .default) { [weak self] _ in
            self?.viewModel.sort(by: .nftCount)
        })
        sheet.addAction(UIAlertAction(title: "Закрыть", style: .cancel))
        present(sheet, animated: true)
    }

    @objc private func refresh() {
        viewModel.load()
    }
}

extension CatalogViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.cells.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: CatalogCell.reuseIdentifier,
            for: indexPath
        ) as? CatalogCell else {
            return UITableViewCell()
        }
        cell.configure(viewModel.cells[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard !isOpeningCollection, let navigationController else { return }
        guard let collection = viewModel.collection(at: indexPath.row) else { return }
        isOpeningCollection = true
        let controller = CollectionViewController(viewModel: CollectionViewModel(collection: collection))
        navigationController.pushViewController(controller, animated: true)
    }
}
