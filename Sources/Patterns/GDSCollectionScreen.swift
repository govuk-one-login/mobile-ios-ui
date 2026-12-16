import UIKit

/// A ``GDSScreen`` whose scrolling area is a collection view, for screens whose main
/// content is a list.
///
/// The collection view is the screen's scroller, so it behaves exactly as a
/// `UICollectionView` normally does: use ``collectionView`` to register cells and
/// set your own `dataSource` and `delegate`. Every section and item in it is yours;
/// the screen never adds sections of its own, so index paths are exactly the ones
/// your data source expects.
///
/// Everything else behaves as it does on a ``GDSScreen``:
/// - `body` content appears above your sections and scrolls with them.
/// - `footer` content is pinned below the scrolling area.
/// - `movableFooter` content is pinned below the scrolling area until it takes up more
///   than a third of the screen (for example at large text sizes); it then moves below
///   your sections and scrolls with them.
///
/// `screenStyle.verticalAlignment` does not apply: content is always top-aligned.
///
/// The screen manages the collection view's top and bottom `contentInset` (to make
/// room for the body and the scrolling footer). Don't set those yourself.
open class GDSCollectionScreen: GDSScreen {
    /// The screen's scrolling area. Register cells, and set `dataSource` and
    /// `delegate`, as for any collection view.
    public var collectionView: UICollectionView {
        screenCollectionView
    }
    
    /// The `body` content, laid out above the collection view's sections.
    private(set) lazy var headerStackView: UIStackView = {
        let result = UIStackView(
            views: viewModel.body.map { configureAsStackView($0) },
            spacing: .zero,
            alignment: viewModel.screenStyle.horizontalAlignment,
            distribution: .equalSpacing
        )
        result.isLayoutMarginsRelativeArrangement = true
        result.directionalLayoutMargins.bottom = DesignSystem.Spacing.small
        result.accessibilityIdentifier = "gds-collection-screen-header-stack-view"
        return result
    }()
    
    /// The movable footer while it's in the scrolling area, laid out below the
    /// collection view's sections. Empty otherwise.
    private(set) lazy var scrollingFooterStackView: UIStackView = {
        let result = UIStackView(
            views: [],
            spacing: .zero,
            alignment: .fill,
            distribution: .fill
        )
        result.accessibilityIdentifier = "gds-collection-screen-scrolling-footer-stack-view"
        return result
    }()
    
    override var scrollingContentView: UIView {
        screenCollectionView
    }
    
    override var firstScrollingContentView: UIView? {
        viewModel.body.isEmpty ? screenCollectionView : headerStackView.arrangedSubviews.first
    }
    
    private let screenCollectionView: LayoutReportingCollectionView
    
    /// Whether the initial content insets have been applied, after which the content
    /// offset is only adjusted if the list is scrolled to the top.
    private var hasAppliedInsets = false
    
    /// - Parameters:
    ///   - viewModel: The screen's content, as for a ``GDSScreen``.
    ///   - collectionViewLayout: The layout for your sections. Any layout can be used.
    public init(
        viewModel: GDSScreenViewModel,
        collectionViewLayout: UICollectionViewLayout
    ) {
        screenCollectionView = LayoutReportingCollectionView(
            frame: .zero,
            collectionViewLayout: collectionViewLayout
        )
        super.init(viewModel: viewModel)
    }
    
    override open func viewDidLayoutSubviews() {
        // `super` decides whether the movable footer belongs in the scrolling area.
        super.viewDidLayoutSubviews()
        layoutHeaderAndScrollingFooter()
    }
    
    override func configureScrollingContent() {
        screenCollectionView.backgroundColor = .clear
        screenCollectionView.accessibilityIdentifier = "gds-collection-screen-collection-view"
        
        // The header and scrolling footer live inside the collection view so they
        // scroll with its content, placed in the space made by its content insets.
        // Their frames are set by `layoutHeaderAndScrollingFooter()`.
        for view in [headerStackView, scrollingFooterStackView] {
            view.translatesAutoresizingMaskIntoConstraints = true
            screenCollectionView.addSubview(view)
        }
        
        // Self-sizing cells, data changes and width changes alter where the header and
        // footer belong without a layout pass of the screen: the collection view only
        // gets its new width after the screen's `viewDidLayoutSubviews`.
        screenCollectionView.onLayoutAffectingChange = { [weak self] in
            self?.layoutHeaderAndScrollingFooter()
        }
        
        // Large titles track this scroll view.
        setContentScrollView(screenCollectionView, for: .top)
    }
    
    override func addMovableFooterToScrollingContent(_ views: [UIView]) {
        for view in views {
            scrollingFooterStackView.addArrangedSubview(view)
        }
        view.setNeedsLayout()
    }
    
    override func removeMovableFooterFromScrollingContent(_ views: [UIView]) {
        for view in views {
            scrollingFooterStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        view.setNeedsLayout()
    }
    
    /// Sizes the header and scrolling footer for the collection view's width, places
    /// them above and below its content, and sets the content insets that make room
    /// for them.
    private func layoutHeaderAndScrollingFooter() {
        let width = screenCollectionView.bounds.width
        guard width > 0 else { return }
        
        let headerHeight = viewModel.body.isEmpty ? 0 : Self.fittingHeight(of: headerStackView, width: width)
        let footerHeight = scrollingFooterStackView.arrangedSubviews.isEmpty
            ? 0
            : Self.fittingHeight(of: scrollingFooterStackView, width: width)
        
        headerStackView.frame = CGRect(x: 0, y: -headerHeight, width: width, height: headerHeight)
        headerStackView.isHidden = headerHeight == 0
        scrollingFooterStackView.frame = CGRect(
            x: 0,
            y: screenCollectionView.contentSize.height,
            width: width,
            height: footerHeight
        )
        scrollingFooterStackView.isHidden = footerHeight == 0
        
        var insets = screenCollectionView.contentInset
        insets.top = headerHeight
        insets.bottom = footerHeight
        guard insets != screenCollectionView.contentInset || !hasAppliedInsets else { return }
        
        // Keep the top of the content (including the header) in view if the list was
        // at the top, as it is when the screen first appears.
        let topOffset = -screenCollectionView.adjustedContentInset.top
        let wasAtTop = !hasAppliedInsets || screenCollectionView.contentOffset.y <= topOffset + 0.5
        
        screenCollectionView.contentInset = insets
        hasAppliedInsets = true
        
        if wasAtTop {
            screenCollectionView.contentOffset.y = -screenCollectionView.adjustedContentInset.top
        }
    }
    
    private static func fittingHeight(of view: UIView, width: CGFloat) -> CGFloat {
        view.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
    }
}

/// Reports the changes that move the screen's header and scrolling footer without a
/// layout pass of the screen: its content height changing (cells self-sizing, data
/// changes) and its own width changing (it is resized after the screen's
/// `viewDidLayoutSubviews`, for example on rotation).
private final class LayoutReportingCollectionView: UICollectionView {
    var onLayoutAffectingChange: (() -> Void)?
    
    private var lastLaidOutWidth: CGFloat = 0
    
    override var contentSize: CGSize {
        didSet {
            guard contentSize.height != oldValue.height else { return }
            onLayoutAffectingChange?()
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width != lastLaidOutWidth else { return }
        lastLaidOutWidth = bounds.width
        onLayoutAffectingChange?()
    }
}
