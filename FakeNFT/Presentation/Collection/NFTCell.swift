import UIKit

final class NFTCell: UICollectionViewCell {
    static let reuseIdentifier = "NFTCell"

    var onLike: (() -> Void)?
    var onCart: (() -> Void)?

    private let coverView = UIImageView()
    private let likeButton = UIButton(type: .system)
    private let likeIndicator = UIActivityIndicatorView(style: .medium)
    private let starsStack = UIStackView()
    private let nameLabel = UILabel()
    private let priceLabel = UILabel()
    private let cartButton = UIButton(type: .system)
    private let cartIndicator = UIActivityIndicatorView(style: .medium)
    private var imageURL: URL?
    private var starViews: [UIImageView] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = AppColor.background

        coverView.translatesAutoresizingMaskIntoConstraints = false
        coverView.contentMode = .scaleAspectFill
        coverView.clipsToBounds = true
        coverView.layer.cornerRadius = 12
        coverView.backgroundColor = AppColor.placeholder

        starsStack.translatesAutoresizingMaskIntoConstraints = false
        starsStack.axis = .horizontal
        starsStack.spacing = 2
        starsStack.distribution = .fillEqually
        for _ in 0..<5 {
            let star = UIImageView(image: UIImage(systemName: "star.fill"))
            star.contentMode = .scaleAspectFit
            starViews.append(star)
            starsStack.addArrangedSubview(star)
        }

        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.font = .systemFont(ofSize: 17, weight: .bold)
        nameLabel.textColor = AppColor.textPrimary
        nameLabel.numberOfLines = 1

        priceLabel.translatesAutoresizingMaskIntoConstraints = false
        priceLabel.font = .systemFont(ofSize: 13, weight: .regular)
        priceLabel.textColor = AppColor.textPrimary

        likeButton.translatesAutoresizingMaskIntoConstraints = false
        likeButton.tintColor = .white
        likeButton.addAction(UIAction { [weak self] _ in
            self?.onLike?()
        }, for: .touchUpInside)

        likeIndicator.translatesAutoresizingMaskIntoConstraints = false
        likeIndicator.hidesWhenStopped = true
        likeIndicator.color = .white
        likeIndicator.isUserInteractionEnabled = false

        cartButton.translatesAutoresizingMaskIntoConstraints = false
        cartButton.tintColor = AppColor.textPrimary
        cartButton.addAction(UIAction { [weak self] _ in
            self?.onCart?()
        }, for: .touchUpInside)

        cartIndicator.translatesAutoresizingMaskIntoConstraints = false
        cartIndicator.hidesWhenStopped = true
        cartIndicator.color = AppColor.textPrimary
        cartIndicator.isUserInteractionEnabled = false

        contentView.addSubview(coverView)
        contentView.addSubview(likeButton)
        contentView.addSubview(likeIndicator)
        contentView.addSubview(starsStack)
        contentView.addSubview(nameLabel)
        contentView.addSubview(priceLabel)
        contentView.addSubview(cartButton)
        contentView.addSubview(cartIndicator)

        NSLayoutConstraint.activate([
            coverView.topAnchor.constraint(equalTo: contentView.topAnchor),
            coverView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            coverView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            coverView.heightAnchor.constraint(equalTo: coverView.widthAnchor),

            likeButton.topAnchor.constraint(equalTo: coverView.topAnchor, constant: 6),
            likeButton.trailingAnchor.constraint(equalTo: coverView.trailingAnchor, constant: -6),
            likeButton.widthAnchor.constraint(equalToConstant: 28),
            likeButton.heightAnchor.constraint(equalToConstant: 28),
            likeIndicator.centerXAnchor.constraint(equalTo: likeButton.centerXAnchor),
            likeIndicator.centerYAnchor.constraint(equalTo: likeButton.centerYAnchor),

            starsStack.topAnchor.constraint(equalTo: coverView.bottomAnchor, constant: 8),
            starsStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            starsStack.heightAnchor.constraint(equalToConstant: 12),
            starsStack.widthAnchor.constraint(equalToConstant: 68),

            cartButton.topAnchor.constraint(equalTo: starsStack.bottomAnchor, constant: 4),
            cartButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            cartButton.widthAnchor.constraint(equalToConstant: 40),
            cartButton.heightAnchor.constraint(equalToConstant: 40),
            cartIndicator.centerXAnchor.constraint(equalTo: cartButton.centerXAnchor),
            cartIndicator.centerYAnchor.constraint(equalTo: cartButton.centerYAnchor),

            nameLabel.topAnchor.constraint(equalTo: cartButton.topAnchor),
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            nameLabel.trailingAnchor.constraint(equalTo: cartButton.leadingAnchor, constant: -4),

            priceLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 4),
            priceLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            priceLabel.trailingAnchor.constraint(equalTo: cartButton.leadingAnchor, constant: -4)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(_ model: NFTCellModel) {
        nameLabel.text = model.name
        priceLabel.text = model.priceText
        likeButton.accessibilityLabel = model.isLiked ? "Удалить из избранного" : "Добавить в избранное"
        likeButton.isEnabled = !model.isLikeLocked
        if model.isSavingLike {
            likeButton.setImage(nil, for: .normal)
            likeIndicator.startAnimating()
        } else {
            likeIndicator.stopAnimating()
            let likeImage = model.isLiked ? "heart.fill" : "heart"
            likeButton.setImage(UIImage(systemName: likeImage), for: .normal)
        }

        cartButton.accessibilityLabel = model.isInCart ? "Удалить из корзины" : "Добавить в корзину"
        cartButton.isEnabled = !model.isCartLocked
        if model.isSavingCart {
            cartButton.setImage(nil, for: .normal)
            cartIndicator.startAnimating()
        } else {
            cartIndicator.stopAnimating()
            let cartImage = model.isInCart ? "xmark" : "cart"
            cartButton.setImage(UIImage(systemName: cartImage), for: .normal)
        }
        let active = AppColor.starActive
        let inactive = AppColor.textSecondary
        for (index, star) in starViews.enumerated() {
            star.tintColor = index < model.rating ? active : inactive
        }
        imageURL = model.imageURL
        coverView.image = nil
        guard let url = model.imageURL else { return }
        ImageLoader.shared.load(url) { [weak self] image in
            guard let self, self.imageURL == url else { return }
            self.coverView.image = image
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageURL = nil
        coverView.image = nil
        likeIndicator.stopAnimating()
        cartIndicator.stopAnimating()
    }
}
