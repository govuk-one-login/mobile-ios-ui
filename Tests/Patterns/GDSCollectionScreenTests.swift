@testable import DesignSystem
import Testing
import UIKit

/// A ``GDSScreen`` whose view model is a ``GDSCollectionScreenViewModel``.
@MainActor
struct GDSCollectionScreenTests: GDSScreenFooterTesting {
    /// A movable footer tall enough to move on a short (landscape) screen but not a tall one.
    private static var threeButtons: [any ContentViewModel] {
        [
            GDSButtonViewModel(title: "One", style: .primary, buttonAction: .action({})),
            GDSButtonViewModel(title: "Two", style: .secondary, buttonAction: .action({})),
            GDSButtonViewModel(title: "Three", style: .secondary, buttonAction: .action({}))
        ]
    }
    
    // MARK: - Choosing the scrolling area
    
    @Test("A plain view model keeps the scroll view and has no collection view")
    func plainViewModelUsesTheScrollView() {
        let sut = GDSScreen(viewModel: TestGDSScreenViewModel(
            screenStyle: .top,
            body: [GDSTextViewModel(title: "Body text")],
            movableFooter: [],
            footer: []
        ))
        sut.loadViewIfNeeded()
        
        #expect(sut.collectionContent == nil)
        #expect(sut.containerStackView.arrangedSubviews.first === sut.scrollingContent?.scrollView)
    }
    
    @Test("A collection view model makes the collection view the scrolling area, above the pinned footer")
    func collectionViewIsTheScrollingArea() throws {
        let sut = makeScreen().screen
        sut.loadViewIfNeeded()
        
        let collectionView = try #require(sut.collectionContent?.collectionView)
        #expect(sut.containerStackView.arrangedSubviews.first === collectionView)
        #expect(sut.containerStackView.arrangedSubviews.last === sut.bottomStackView)
        // The scroll view belongs to the scroll view content, which isn't created.
        #expect(sut.scrollingContent == nil)
    }
    
    @Test("The view model gets the screen's collection view once the view loads, exactly once")
    func collectionViewDidLoadIsCalledOnce() throws {
        let (sut, viewModel) = makeScreen()
        #expect(viewModel.loadedCollectionViews.isEmpty)
        
        sut.loadViewIfNeeded()
        sut.view.setNeedsLayout()
        sut.view.layoutIfNeeded()
        
        #expect(viewModel.loadedCollectionViews.count == 1)
        #expect(viewModel.loadedCollectionViews.first === sut.collectionContent?.collectionView)
    }
    
    @Test("The screen leaves the data source and delegate to the view model")
    func dataSourceAndDelegateBelongToTheViewModel() throws {
        let sut = makeScreen(dataSource: nil).screen
        sut.loadViewIfNeeded()
        
        let collectionView = try #require(sut.collectionContent?.collectionView)
        #expect(collectionView.dataSource == nil)
        #expect(collectionView.delegate == nil)
    }
    
    @Test("The view model can replace the collection view's default identifier")
    func viewModelCanSetTheIdentifier() throws {
        let sut = makeScreen(accessibilityIdentifier: "custom-list").screen
        sut.loadViewIfNeeded()
        
        #expect(try #require(sut.collectionContent?.collectionView).accessibilityIdentifier == "custom-list")
    }
    
    @Test("Sections and index paths are exactly the view model's")
    func sectionsAreTheViewModels() throws {
        let sut = makeScreen(dataSource: TestListDataSource(itemCounts: [3, 5])).screen
        layout(sut, at: CGSize(width: 390, height: 800))
        let collectionView = try #require(sut.collectionContent?.collectionView)
        
        #expect(collectionView.numberOfSections == 2)
        #expect(collectionView.numberOfItems(inSection: 0) == 3)
        #expect(collectionView.numberOfItems(inSection: 1) == 5)
        
        let cell = collectionView.cellForItem(at: IndexPath(item: 2, section: 1))
        #expect(cell?.accessibilityIdentifier == "item-1-2")
    }
    
    // MARK: - Body
    
    @Test("The body sits above the sections, is in view at the top, and has room made for it")
    func bodyIsAboveTheSections() throws {
        let sut = makeScreen(body: [GDSTextViewModel(title: "Body text")]).screen
        layout(sut, at: CGSize(width: 390, height: 800))
        let collectionView = try #require(sut.collectionContent?.collectionView)
        let header = try #require(sut.collectionContent?.bodyStackView)
        
        #expect(header.superview === collectionView)
        #expect(!header.isHidden)
        #expect(header.frame.height > 0)
        #expect(header.frame.maxY == 0)
        #expect(header.frame.width == collectionView.bounds.width)
        #expect(collectionView.contentInset.top == header.frame.height)
        // Scrolled to the very top, so the body is visible when the screen appears.
        #expect(collectionView.contentOffset.y == -collectionView.adjustedContentInset.top)
    }
    
    @Test("With no body, the space above the sections is the screen style's top padding")
    func noBody() throws {
        let sut = makeScreen(body: []).screen
        layout(sut, at: CGSize(width: 390, height: 800))
        let collectionView = try #require(sut.collectionContent?.collectionView)
        
        #expect(try #require(sut.collectionContent?.bodyStackView).isHidden)
        #expect(collectionView.contentInset.top == GDSScreenStyle.top.defaultVerticalPadding.topPadding)
        #expect(collectionView.contentInset.top > 0)
        // Scrolled to the very top, so the space above the first section is visible.
        #expect(collectionView.contentOffset.y == -collectionView.adjustedContentInset.top)
    }
    
    @Test("VoiceOver starts at the first body item, or the list when there is no body")
    func initialVoiceOverView() throws {
        let withBody = makeScreen(body: [GDSTextViewModel(title: "Body text")]).screen
        withBody.loadViewIfNeeded()
        let firstBodyItem = try #require(withBody.collectionContent?.bodyStackView.arrangedSubviews.first)
        #expect(try withBody.initialVoiceOverView === firstBodyItem)
        
        let withoutBody = makeScreen(body: []).screen
        withoutBody.loadViewIfNeeded()
        #expect(try withoutBody.initialVoiceOverView === withoutBody.collectionContent?.collectionView)
    }
    
    // MARK: - Width changes
    
    @Test("Cells and the body follow the width when the screen goes from portrait to landscape")
    func cellsFollowTheWidth() throws {
        let sut = makeScreen().screen
        layout(sut, at: CGSize(width: 390, height: 800))
        let collectionView = try #require(sut.collectionContent?.collectionView)
        let portraitCell = try #require(collectionView.cellForItem(at: IndexPath(item: 0, section: 0)))
        #expect(portraitCell.frame.width == collectionView.bounds.width)
        
        layout(sut, at: CGSize(width: 800, height: 390))
        let landscapeCell = try #require(collectionView.cellForItem(at: IndexPath(item: 0, section: 0)))
        #expect(collectionView.bounds.width == 800)
        #expect(landscapeCell.frame.width == collectionView.bounds.width)
        #expect(sut.collectionContent?.bodyStackView.frame.width == 800)
    }
    
    // MARK: - Movable footer
    
    @Test("""
    The movable footer moves below the sections when it is too tall for the screen, \
    and returns to the pinned footer when there is room again
    """)
    func movableFooterMovesBelowTheSections() throws {
        let sut = makeScreen(movableFooter: Self.threeButtons).screen
        let portrait = CGSize(width: 390, height: 800)
        let landscape = CGSize(width: 800, height: 220)
        
        // Short relative to the screen: pinned.
        layout(sut, at: portrait)
        let collectionView = try #require(sut.collectionContent?.collectionView)
        let scrollingFooter = try #require(sut.collectionContent?.scrollingFooterStackView)
        #expect(sut.isMovableFooterInScrollView == false)
        #expect(sut.bottomStackView.arrangedSubviews.count == 3)
        #expect(scrollingFooter.isHidden)
        #expect(collectionView.contentInset.bottom == 0)
        
        // More than a third of a short screen: below the sections, scrolling with them.
        layout(sut, at: landscape)
        #expect(sut.isMovableFooterInScrollView == true)
        #expect(sut.bottomStackView.arrangedSubviews.isEmpty)
        #expect(scrollingFooter.arrangedSubviews.count == 3)
        #expect(!scrollingFooter.isHidden)
        #expect(scrollingFooter.frame.minY == collectionView.contentSize.height)
        #expect(scrollingFooter.frame.height > 0)
        #expect(collectionView.contentInset.bottom == scrollingFooter.frame.height)
        
        // Room again: back to the pinned footer.
        layout(sut, at: portrait)
        #expect(sut.isMovableFooterInScrollView == false)
        #expect(sut.bottomStackView.arrangedSubviews.count == 3)
        #expect(scrollingFooter.arrangedSubviews.isEmpty)
        #expect(collectionView.contentInset.bottom == 0)
    }
    
    @Test("The scrolling footer follows the end of the content when the data changes")
    func scrollingFooterFollowsTheContent() throws {
        let dataSource = TestListDataSource(itemCounts: [3])
        let sut = makeScreen(dataSource: dataSource, movableFooter: Self.threeButtons).screen
        layout(sut, at: CGSize(width: 800, height: 220))
        let collectionView = try #require(sut.collectionContent?.collectionView)
        let scrollingFooter = try #require(sut.collectionContent?.scrollingFooterStackView)
        #expect(sut.isMovableFooterInScrollView == true)
        let shortContentHeight = collectionView.contentSize.height
        
        dataSource.itemCounts = [10]
        collectionView.reloadData()
        collectionView.layoutIfNeeded()
        
        #expect(collectionView.contentSize.height > shortContentHeight)
        #expect(scrollingFooter.frame.minY == collectionView.contentSize.height)
    }
    
    // MARK: - Helpers
    
    private func makeScreen(
        dataSource: TestListDataSource? = TestListDataSource(itemCounts: [3]),
        body: [any ContentViewModel] = [GDSTextViewModel(title: "Body text")],
        movableFooter: [any ContentViewModel] = [],
        accessibilityIdentifier: String? = nil
    ) -> (screen: GDSScreen, viewModel: TestCollectionScreenViewModel) {
        let viewModel = TestCollectionScreenViewModel(
            body: body,
            movableFooter: movableFooter,
            dataSource: dataSource,
            accessibilityIdentifier: accessibilityIdentifier
        )
        return (GDSScreen(viewModel: viewModel), viewModel)
    }
}

// MARK: - Test types

/// A collection screen view model with one full-width, 60pt row per item. It holds its
/// data source, as a consumer's view model would.
@MainActor
private final class TestCollectionScreenViewModel: GDSCollectionScreenViewModel, GDSScreenViewModel {
    let screenStyle: GDSScreenStyle = .top
    let body: [any ContentViewModel]
    let movableFooter: [any ContentViewModel]
    let footer: [any ContentViewModel] = []
    
    /// Every collection view passed to ``collectionViewDidLoad(_:)``.
    private(set) var loadedCollectionViews: [UICollectionView] = []
    
    private let dataSource: TestListDataSource?
    private let accessibilityIdentifier: String?
    
    init(
        body: [any ContentViewModel],
        movableFooter: [any ContentViewModel],
        dataSource: TestListDataSource?,
        accessibilityIdentifier: String?
    ) {
        self.body = body
        self.movableFooter = movableFooter
        self.dataSource = dataSource
        self.accessibilityIdentifier = accessibilityIdentifier
    }
    
    func makeCollectionViewLayout() -> UICollectionViewLayout {
        let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .absolute(60))
        let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [NSCollectionLayoutItem(layoutSize: size)])
        return UICollectionViewCompositionalLayout(section: NSCollectionLayoutSection(group: group))
    }
    
    func collectionViewDidLoad(_ collectionView: UICollectionView) {
        loadedCollectionViews.append(collectionView)
        collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: TestListDataSource.reuseIdentifier)
        collectionView.dataSource = dataSource
        if let accessibilityIdentifier {
            collectionView.accessibilityIdentifier = accessibilityIdentifier
        }
    }
}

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
