import DesignSystem
import UIKit

/// A demo collection screen: a `GDSScreen` whose view model is a
/// `GDSCollectionScreenViewModel`. The `body` appears above the list and the `footer` is
/// pinned below. The list is an ordinary collection view with its own data source,
/// layout and cells.
final class DemoCollectionScreenViewModel: GDSCollectionScreenViewModel, GDSScreenViewModel {
    let screenStyle: GDSScreenStyle
    let body: [any ContentViewModel]
    let movableFooter: [any ContentViewModel]
    let footer: [any ContentViewModel]
    let backgroundColor: UIColor?
    let footerBackgroundColor: UIColor?
    
    /// Retained here, as the collection view holds its data source weakly.
    private let dataSource: DemoCollectionDataSource
    
    /// - Parameters:
    ///   - content: The screen's body and footers.
    ///   - items: The list's items.
    init(content: GDSScreenViewModel, items: [String]) {
        screenStyle = content.screenStyle
        body = content.body
        movableFooter = content.movableFooter
        footer = content.footer
        backgroundColor = content.backgroundColor
        footerBackgroundColor = content.footerBackgroundColor
        dataSource = DemoCollectionDataSource(items: items)
    }
    
    /// One full-width item per row. Widths are relative to the collection view and
    /// heights are estimated, so each cell sizes itself to its text: it grows with
    /// Dynamic Type and follows the width when the device rotates.
    func makeCollectionViewLayout() -> UICollectionViewLayout {
        let size = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1),
            heightDimension: .estimated(60)
        )
        let item = NSCollectionLayoutItem(layoutSize: size)
        let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [item])
        
        let section = NSCollectionLayoutSection(group: group)
        section.interGroupSpacing = 8
        section.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)
        
        return UICollectionViewCompositionalLayout(section: section)
    }
    
    func collectionViewDidLoad(_ collectionView: UICollectionView) {
        collectionView.register(DemoCell.self, forCellWithReuseIdentifier: DemoCell.reuseIdentifier)
        collectionView.dataSource = dataSource
    }
}

private final class DemoCollectionDataSource: NSObject, UICollectionViewDataSource {
    private let items: [String]
    
    init(items: [String]) {
        self.items = items
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: DemoCell.reuseIdentifier,
            for: indexPath
        ) as? DemoCell else {
            return UICollectionViewCell()
        }
        cell.configure(with: items[indexPath.item])
        return cell
    }
}

/// Simple demo cell with a label that scales with Dynamic Type and wraps, so the
/// cell's height follows the text size.
private final class DemoCell: UICollectionViewCell {
    static let reuseIdentifier = "DemoCell"
    
    private let label = UILabel()
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .secondarySystemBackground
        contentView.layer.cornerRadius = 10
        
        label.font = .preferredFont(forTextStyle: .body)
        // Update the font when the user changes the text size.
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(label)
        
        // Below required so the estimated height used before the cell is measured
        // doesn't produce unsatisfiable-constraint warnings.
        let bottom = label.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16)
        bottom.priority = .required - 1
        
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            label.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            bottom
        ])
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func configure(with text: String) {
        label.text = text
    }
}
