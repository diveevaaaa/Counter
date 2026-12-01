import UIKit

final class NFTCell: UICollectionViewCell {
    static let reuseIdentifier = "NFTCell"

    private let coverView = UIImageView()
    private let starsStack = UIStackView()
    private let nameLabel = UILabel()
    private let priceLabel = UILabel()
    private var imageURL: URL?
    private var starViews: [UIImageView] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .white

        coverView.translatesAutoresizingMaskIntoConstraints = false
        coverView.contentMode = .scaleAspectFill
        coverView.clipsToBounds = true
        coverView.layer.cornerRadius = 12
        coverView.backgroundColor = UIColor(white: 0.95, alpha: 1)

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
        nameLabel.textColor = UIColor(red: 26 / 255, green: 27 / 255, blue: 34 / 255, alpha: 1)
        nameLabel.numberOfLines = 1

        priceLabel.translatesAutoresizingMaskIntoConstraints = false
        priceLabel.font = .systemFont(ofSize: 13, weight: .regular)
        priceLabel.textColor = UIColor(red: 26 / 255, green: 27 / 255, blue: 34 / 255, alpha: 1)

        contentView.addSubview(coverView)
        contentView.addSubview(starsStack)
        contentView.addSubview(nameLabel)
        contentView.addSubview(priceLabel)

        NSLayoutConstraint.activate([
            coverView.topAnchor.constraint(equalTo: contentView.topAnchor),
            coverView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            coverView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            coverView.heightAnchor.constraint(equalTo: coverView.widthAnchor),

            starsStack.topAnchor.constraint(equalTo: coverView.bottomAnchor, constant: 8),
            starsStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            starsStack.heightAnchor.constraint(equalToConstant: 12),
            starsStack.widthAnchor.constraint(equalToConstant: 68),

            nameLabel.topAnchor.constraint(equalTo: starsStack.bottomAnchor, constant: 4),
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            nameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),

            priceLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 4),
            priceLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            priceLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(_ model: NFTCellModel) {
        nameLabel.text = model.name
        priceLabel.text = model.priceText
        let active = UIColor(red: 254 / 255, green: 191 / 255, blue: 14 / 255, alpha: 1)
        let inactive = UIColor(red: 174 / 255, green: 175 / 255, blue: 180 / 255, alpha: 1)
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
    }
}
