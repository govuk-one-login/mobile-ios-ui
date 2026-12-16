@testable import DesignSystem
import Testing
import UIKit

@MainActor
struct GDSCollectionScreenTests: GDSScreenFooterTesting {
    // MARK: - Structure
    
    @Test("The collection view is the screen's scrolling area, above the pinned footer")
    func collectionViewIsTheScrollingArea() {
        let sut = makeScreen()
        sut.loadViewIfNeeded()
        
        #expect(sut.containerStackView.arrangedSubviews.first === sut.collectionView)
        #expect(sut.containerStackView.arrangedSubviews.last === sut.bottomStackView)
        #expect(!sut.view.allSubviews.contains { $0 === sut.scrollView })
    }
    
    @Test("The screen leaves the data source and delegate to the consumer")
    func dataSourceAndDelegateBelongToTheConsumer() {
        let sut = makeScreen(dataSource: nil)
        sut.loadViewIfNeeded()
        
        #expect(sut.collectionView.dataSource == nil)
        #expect(sut.collectionView.delegate == nil)
    }
    
    @Test("Sections and index paths are exactly the consumer's")
    func sectionsAreTheConsumers() {
        let dataSource = TestListDataSource(itemCounts: [3, 5])
        let sut = makeScreen(dataSource: dataSource)
        layout(sut, at: CGSize(width: 390, height: 800))
        
        #expect(sut.collectionView.numberOfSections == 2)
        #expect(sut.collectionView.numberOfItems(inSection: 0) == 3)
        #expect(sut.collectionView.numberOfItems(inSection: 1) == 5)
        
        let cell = sut.collectionView.cellForItem(at: IndexPath(item: 2, section: 1))
        #expect(cell?.accessibilityIdentifier == "item-1-2")
    }
    
    // MARK: - Body
    
    @Test("The body sits above the sections, is in view at the top, and has room made for it")
    func bodyIsAboveTheSections() throws {
        let sut = makeScreen(body: [GDSTextViewModel(title: "Body text")])
        layout(sut, at: CGSize(width: 390, height: 800))
        
        let header = sut.headerStackView
        #expect(header.superview === sut.collectionView)
        #expect(!header.isHidden)
        #expect(header.frame.height > 0)
        #expect(header.frame.maxY == 0)
        #expect(header.frame.width == sut.collectionView.bounds.width)
        #expect(sut.collectionView.contentInset.top == header.frame.height)
        // Scrolled to the very top, so the body is visible when the screen appears.
        #expect(sut.collectionView.contentOffset.y == -sut.collectionView.adjustedContentInset.top)
    }
    
    @Test("With no body, nothing is added above the sections")
    func noBody() {
        let sut = makeScreen(body: [])
        layout(sut, at: CGSize(width: 390, height: 800))
        
        #expect(sut.headerStackView.isHidden)
        #expect(sut.collectionView.contentInset.top == 0)
    }
    
    @Test("VoiceOver starts at the first body item, or the list when there is no body")
    func initialVoiceOverView() throws {
        let withBody = makeScreen(body: [GDSTextViewModel(title: "Body text")])
        withBody.loadViewIfNeeded()
        #expect(try withBody.initialVoiceOverView === withBody.headerStackView.arrangedSubviews.first)
        
        let withoutBody = makeScreen(body: [])
        withoutBody.loadViewIfNeeded()
        #expect(try withoutBody.initialVoiceOverView === withoutBody.collectionView)
    }
    
    // MARK: - Width changes
    
    @Test("Cells follow the width when the screen goes from portrait to landscape")
    func cellsFollowTheWidth() throws {
        let sut = makeScreen()
        layout(sut, at: CGSize(width: 390, height: 800))
        let portraitCell = try #require(sut.collectionView.cellForItem(at: IndexPath(item: 0, section: 0)))
        #expect(portraitCell.frame.width == sut.collectionView.bounds.width)
        
        layout(sut, at: CGSize(width: 800, height: 390))
        let landscapeCell = try #require(sut.collectionView.cellForItem(at: IndexPath(item: 0, section: 0)))
        #expect(sut.collectionView.bounds.width == 800)
        #expect(landscapeCell.frame.width == sut.collectionView.bounds.width)
        #expect(sut.headerStackView.frame.width == 800)
    }
    
    // MARK: - Movable footer
    
    @Test("""
    The movable footer moves below the sections when it is too tall for the screen, \
    and returns to the pinned footer when there is room again
    """)
    func movableFooterMovesBelowTheSections() throws {
        let sut = makeScreen(
            movableFooter: [
                GDSButtonViewModel(title: "One", style: .primary, buttonAction: .action({})),
                GDSButtonViewModel(title: "Two", style: .secondary, buttonAction: .action({})),
                GDSButtonViewModel(title: "Three", style: .secondary, buttonAction: .action({}))
            ]
        )
        let portrait = CGSize(width: 390, height: 800)
        let landscape = CGSize(width: 800, height: 220)
        
        // Short relative to the screen: pinned.
        layout(sut, at: portrait)
        #expect(sut.isMovableFooterInScrollView == false)
        #expect(sut.bottomStackView.arrangedSubviews.count == 3)
        #expect(sut.scrollingFooterStackView.isHidden)
        #expect(sut.collectionView.contentInset.bottom == 0)
        
        // More than a third of a short screen: below the sections, scrolling with them.
        layout(sut, at: landscape)
        #expect(sut.isMovableFooterInScrollView == true)
        #expect(sut.bottomStackView.arrangedSubviews.isEmpty)
        #expect(sut.scrollingFooterStackView.arrangedSubviews.count == 3)
        #expect(!sut.scrollingFooterStackView.isHidden)
        #expect(sut.scrollingFooterStackView.frame.minY == sut.collectionView.contentSize.height)
        #expect(sut.scrollingFooterStackView.frame.height > 0)
        #expect(sut.collectionView.contentInset.bottom == sut.scrollingFooterStackView.frame.height)
        
        // Room again: back to the pinned footer.
        layout(sut, at: portrait)
        #expect(sut.isMovableFooterInScrollView == false)
        #expect(sut.bottomStackView.arrangedSubviews.count == 3)
        #expect(sut.scrollingFooterStackView.arrangedSubviews.isEmpty)
        #expect(sut.collectionView.contentInset.bottom == 0)
    }
    
    @Test("The scrolling footer follows the end of the content when the data changes")
    func scrollingFooterFollowsTheContent() throws {
        let dataSource = TestListDataSource(itemCounts: [3])
        let sut = makeScreen(
            dataSource: dataSource,
            movableFooter: [
                GDSButtonViewModel(title: "One", style: .primary, buttonAction: .action({})),
                GDSButtonViewModel(title: "Two", style: .secondary, buttonAction: .action({})),
                GDSButtonViewModel(title: "Three", style: .secondary, buttonAction: .action({}))
            ]
        )
        layout(sut, at: CGSize(width: 800, height: 220))
        #expect(sut.isMovableFooterInScrollView == true)
        let shortContentHeight = sut.collectionView.contentSize.height
        
        dataSource.itemCounts = [10]
        sut.collectionView.reloadData()
        sut.collectionView.layoutIfNeeded()
        
        #expect(sut.collectionView.contentSize.height > shortContentHeight)
        #expect(sut.scrollingFooterStackView.frame.minY == sut.collectionView.contentSize.height)
    }
    
    // MARK: - Helpers
    
    private func makeScreen(
        dataSource: TestListDataSource? = TestListDataSource(itemCounts: [3]),
        body: [any ContentViewModel] = [GDSTextViewModel(title: "Body text")],
        movableFooter: [any ContentViewModel] = []
    ) -> GDSCollectionScreen {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .top,
            body: body,
            movableFooter: movableFooter,
            footer: []
        )
        let sut = GDSCollectionScreen(viewModel: viewModel, collectionViewLayout: Self.makeListLayout())
        sut.collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: TestListDataSource.reuseIdentifier)
        if let dataSource {
            sut.collectionView.dataSource = dataSource
            // Kept alive for the test: the collection view holds it weakly.
            retainedDataSources.append(dataSource)
        }
        return sut
    }
    
    /// One full-width, 60pt row per item.
    private static func makeListLayout() -> UICollectionViewLayout {
        let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(60))
        let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
        return UICollectionViewCompositionalLayout(section: NSCollectionLayoutSection(group: group))
    }
}

/// Test data sources live for the duration of the test process; there are few.
@MainActor private var retainedDataSources: [TestListDataSource] = []

@MainActor
private final class TestListDataSource: NSObject, UICollectionViewDataSource {
    static let reuseIdentifier = "cell"
    var itemCounts: [Int]
    
    init(itemCounts: [Int]) {
        self.itemCounts = itemCounts
    }
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        itemCounts.count
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        itemCounts[section]
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: Self.reuseIdentifier, for: indexPath)
        cell.accessibilityIdentifier = "item-\(indexPath.section)-\(indexPath.item)"
        return cell
    }
}

private extension UIView {
    var allSubviews: [UIView] {
        subviews + subviews.flatMap(\.allSubviews)
    }
}
