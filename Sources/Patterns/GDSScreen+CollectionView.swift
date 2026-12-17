import UIKit

@MainActor
protocol GDSScreenContent {
    var scrollingContentView: UIView { get }
    var firstScrollingContentView: UIView? { get }
    
    func configureScrollingContent(screen: GDSScreen)
    func addMovableFooterToScrollingContent(_ views: [UIView], screen: GDSScreen)
    func removeMovableFooterFromScrollingContent(_ views: [UIView], screen: GDSScreen)
}

@MainActor
final class ScrollingScreenContent: GDSScreenContent {
    let scrollview: UIScrollView
    
    /// The view that fills the space above the pinned footer and does the scrolling.
    var scrollingContentView: UIView {
        scrollView
    }
    
    /// The first view in the scrolling area, which receives VoiceOver focus when
    /// the screen appears.
    var firstScrollingContentView: UIView? {
        scrollViewInnerStackView.arrangedSubviews.first
    }
    
    
    init(scrollview: UIScrollView) {
        self.scrollview = scrollview
    }
    
    /// Sets up the scrolling area once it is in the view hierarchy.
    func configureScrollingContent(screen: GDSScreen) {
        screen.addRelativeViewConstraints()
    }
    
    /// Places the movable footer at the end of the scrolling area: after the body, or
    /// below a collection view's sections.
    func addMovableFooterToScrollingContent(_ views: [UIView], screen: GDSScreen) {
        for view in views {
            screen.scrollViewInnerStackView.addArrangedSubview(view)
        }
    }
    
    /// Removes the movable footer from the scrolling area so it can return to the
    /// pinned footer.
    func removeMovableFooterFromScrollingContent(_ views: [UIView], screen: GDSScreen) {
        for view in views {
            scrollViewInnerStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
    }
}

/// The scrolling area of a ``GDSScreen`` whose view model is a
/// ``GDSCollectionScreenViewModel``: a collection view, with the screen's `body` laid
/// out above its sections and the movable footer (while it's in the scrolling area)
/// below them.
///
/// The body and footer live inside the collection view so they scroll with its
/// content, placed in the space made by its top and bottom content insets. They are
/// never sections, so the consumer's index paths are untouched.
@MainActor
final class CollectionScreenContent: GDSScreenContent {
    let scrollingContentView: UIView
    
    let firstScrollingContentView: UIView?
    
    /// The `body` content, laid out above the collection view's sections.
    let bodyStackView: UIStackView
    
    /// The movable footer while it's in the scrolling area, laid out below the
    /// collection view's sections. Empty otherwise.
    let scrollingFooterStackView: UIStackView
    
    var collectionView: UICollectionView {
        layoutReportingCollectionView
    }
    
    /// The first view in the scrolling area: the first body item, or the list itself
    /// when there is no body.
    var firstView: UIView? {
        hasBody ? bodyStackView.arrangedSubviews.first : layoutReportingCollectionView
    }
    
    private let layoutReportingCollectionView: LayoutReportingCollectionView
    private let hasBody: Bool
    
    /// Whether the initial content insets have been applied, after which the content
    /// offset is only adjusted if the list is scrolled to the top.
    private var hasAppliedInsets = false
    
    let collectionViewDidLoad: (UICollectionView) -> Void
    
    init(
        viewModel: GDSCollectionScreenViewModel & GDSScreenViewModel,
        bodyViews: [UIView]
    ) {
        let layout = viewModel.makeCollectionViewLayout()
        collectionViewDidLoad = viewModel.collectionViewDidLoad
        
        layoutReportingCollectionView = LayoutReportingCollectionView(frame: .zero, collectionViewLayout: layout)
        hasBody = !bodyViews.isEmpty
        
        
        bodyStackView = UIStackView(
            views: bodyViews,
            spacing: .zero,
            alignment: viewModel.screenStyle.horizontalAlignment,
            distribution: .equalSpacing
        )
        bodyStackView.isLayoutMarginsRelativeArrangement = true
        bodyStackView.directionalLayoutMargins.bottom = viewModel.screenStyle.defaultVerticalPadding.bottomPadding
        bodyStackView.directionalLayoutMargins.top = viewModel.screenStyle.defaultVerticalPadding.topPadding
        bodyStackView.accessibilityIdentifier = "gds-screen-collection-header-stack-view"
        
        scrollingFooterStackView = UIStackView(
            views: [],
            spacing: .zero,
            alignment: .fill,
            distribution: .fill
        )
        scrollingFooterStackView.accessibilityIdentifier = "gds-screen-collection-scrolling-footer-stack-view"
    }
    
    func configureScrollingContent(screen: GDSScreen) {
        install(in: screen)
        collectionViewDidLoad(collectionView)
    }
    
    func addMovableFooterToScrollingContent(_ views: [UIView], screen: GDSScreen) {
        addMovableFooter(views)
        screen.view.setNeedsLayout()
    }
    
    func removeMovableFooterFromScrollingContent(_ views: [UIView], screen: GDSScreen) {
        removeMovableFooter(views)
        screen.view.setNeedsLayout()
    }
    
    /// Sets up the collection view once it is in the screen's view hierarchy.
    private func install(in screen: UIViewController) {
        layoutReportingCollectionView.backgroundColor = .clear
        layoutReportingCollectionView.accessibilityIdentifier = "gds-screen-collection-view"
        
        // Frames are set by `layoutHeaderAndScrollingFooter()`.
        for view in [bodyStackView, scrollingFooterStackView] {
            view.translatesAutoresizingMaskIntoConstraints = true
            layoutReportingCollectionView.addSubview(view)
        }
        
        // Self-sizing cells, data changes and width changes alter where the header and
        // footer belong without a layout pass of the screen: the collection view only
        // gets its new width after the screen's `viewDidLayoutSubviews`.
        layoutReportingCollectionView.onLayoutAffectingChange = { [weak self] in
            self?.layoutHeaderAndScrollingFooter()
        }
        
        // Large titles track this scroll view.
        screen.setContentScrollView(layoutReportingCollectionView, for: .top)
    }
    
    private func addMovableFooter(_ views: [UIView]) {
        for view in views {
            scrollingFooterStackView.addArrangedSubview(view)
        }
    }
    
    private func removeMovableFooter(_ views: [UIView]) {
        for view in views {
            scrollingFooterStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
    }
    
    /// Sizes the header and scrolling footer for the collection view's width, places
    /// them above and below its content, and sets the content insets that make room
    /// for them.
    private func layoutHeaderAndScrollingFooter() {
        let collectionView = layoutReportingCollectionView
        let width = collectionView.bounds.width
        guard width > 0 else { return }
        
        let headerHeight = hasBody ? Self.fittingHeight(of: bodyStackView, width: width) : 0
        let footerHeight = scrollingFooterStackView.arrangedSubviews.isEmpty
            ? 0
            : Self.fittingHeight(of: scrollingFooterStackView, width: width)
        
        bodyStackView.frame = CGRect(x: 0, y: -headerHeight, width: width, height: headerHeight)
        bodyStackView.isHidden = headerHeight == 0
        scrollingFooterStackView.frame = CGRect(
            x: 0,
            y: collectionView.contentSize.height,
            width: width,
            height: footerHeight
        )
        scrollingFooterStackView.isHidden = footerHeight == 0
        
        var insets = collectionView.contentInset
        insets.top = headerHeight /* + DesignSystem.Spacing.default*/
        insets.bottom = footerHeight
        guard insets != collectionView.contentInset || !hasAppliedInsets else { return }
        
        // Keep the top of the content (including the header) in view if the list was
        // at the top, as it is when the screen first appears.
        let topOffset = -collectionView.adjustedContentInset.top
        let wasAtTop = !hasAppliedInsets || collectionView.contentOffset.y <= topOffset + 0.5
        
        collectionView.contentInset = insets
        hasAppliedInsets = true
        
        if wasAtTop {
            collectionView.contentOffset.y = -collectionView.adjustedContentInset.top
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
