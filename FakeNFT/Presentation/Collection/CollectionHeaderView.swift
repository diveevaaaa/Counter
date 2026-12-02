import UIKit

final class CollectionHeaderView: UICollectionReusableView {
    static let reuseIdentifier = "CollectionHeaderView"

    var onAuthorTap: (() -> Void)?

    private let coverView = UIImageView()
    private let nameLabel = UILabel()
    private let authorButton = UIButton(type: .system)
    private let descriptionLabel = UILabel()
    private var coverURL: URL?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white

        coverView.translatesAutoresizingMaskIntoConstraints = false
        coverView.contentMode = .scaleAspectFill
        coverView.clipsToBounds = true
        coverView.backgroundColor = UIColor(white: 0.95, alpha: 1)

        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.font = .systemFont(ofSize: 22, weight: .bold)
        nameLabel.textColor = UIColor(red: 26 / 255, green: 27 / 255, blue: 34 / 255, alpha: 1)
        nameLabel.numberOfLines = 0

        authorButton.translatesAutoresizingMaskIntoConstraints = false
        authorButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .regular)
        authorButton.tintColor = UIColor(red: 10 / 255, green: 132 / 255, blue: 1, alpha: 1)
        authorButton.contentHorizontalAlignment = .leading
        authorButton.addAction(UIAction { [weak self] _ in
            self?.onAuthorTap?()
        }, for: .touchUpInside)

        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.font = .systemFont(ofSize: 13, weight: .regular)
        descriptionLabel.textColor = UIColor(red: 26 / 255, green: 27 / 255, blue: 34 / 255, alpha: 1)
        descriptionLabel.numberOfLines = 0

        addSubview(coverView)
        addSubview(nameLabel)
        addSubview(authorButton)
        addSubview(descriptionLabel)

        NSLayoutConstraint.activate([
            coverView.topAnchor.constraint(equalTo: topAnchor),
            coverView.leadingAnchor.constraint(equalTo: leadingAnchor),
            coverView.trailingAnchor.constraint(equalTo: trailingAnchor),
            coverView.heightAnchor.constraint(equalToConstant: 250),

            nameLabel.topAnchor.constraint(equalTo: coverView.bottomAnchor, constant: 16),
            nameLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            nameLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),

            authorButton.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 8),
            authorButton.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            authorButton.trailingAnchor.constraint(lessThanOrEqualTo: nameLabel.trailingAnchor),

            descriptionLabel.topAnchor.constraint(equalTo: authorButton.bottomAnchor, constant: 8),
            descriptionLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            descriptionLabel.trailingAnchor.constraint(equalTo: nameLabel.trailingAnchor),
            descriptionLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func fittingHeight(for width: CGFloat, title: String, author: String, description: String) -> CGFloat {
        nameLabel.text = title
        authorButton.setTitle(author, for: .normal)
        descriptionLabel.text = description
        let textWidth = max(width - 32, 0)
        nameLabel.preferredMaxLayoutWidth = textWidth
        descriptionLabel.preferredMaxLayoutWidth = textWidth
        let size = systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        return ceil(size.height)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let textWidth = max(bounds.width - 32, 0)
        if nameLabel.preferredMaxLayoutWidth != textWidth {
            nameLabel.preferredMaxLayoutWidth = textWidth
        }
        if descriptionLabel.preferredMaxLayoutWidth != textWidth {
            descriptionLabel.preferredMaxLayoutWidth = textWidth
        }
    }

    func configure(title: String, author: String, description: String, coverURL: URL?) {
        nameLabel.text = title
        authorButton.setTitle(author, for: .normal)
        descriptionLabel.text = description
        self.coverURL = coverURL
        coverView.image = nil
        guard let coverURL else { return }
        ImageLoader.shared.load(coverURL) { [weak self] image in
            guard let self, self.coverURL == coverURL else { return }
            self.coverView.image = image
        }
    }
}
