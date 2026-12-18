import UIKit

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
    /// The `body` content, laid out above the collection view's sections.
    let bodyStackView: UIStackView
    
    /// The movable footer while it's in the scrolling area, laid out below the
    /// collection view's sections. Empty otherwise.
    let scrollingFooterStackView: UIStackView
    
    var collectionView: UICollectionView {
        layoutReportingCollectionView
    }
    
    var scrollingContentView: UIView {
        layoutReportingCollectionView
    }
    
    /// The first body item, or the list itself when there is no body.
    var firstScrollingContentView: UIView? {
        hasBody ? bodyStackView.arrangedSubviews.first : layoutReportingCollectionView
    }
    
    private let layoutReportingCollectionView: LayoutReportingCollectionView
    private let hasBody: Bool
    
    /// The space above the first section when there is no body: the screen style's
    /// top padding.
    private let topPaddingWithoutBody: CGFloat
    
    /// Asked for the collection view's layout, and given the collection view once it's
    /// in place. Held strongly, as the screen holds its view model.
    private let collectionViewModel: GDSCollectionScreenViewModel
    
    /// The screen's view, laid out again when the movable footer moves in or out so
    /// the header and scrolling footer are re-placed.
    private weak var screenView: UIView?
    
    /// Whether the initial content insets have been applied, after which the content
    /// offset is only adjusted if the list is scrolled to the top.
    private var hasAppliedInsets = false
    
    init(
        viewModel: GDSCollectionScreenViewModel,
        bodyStackView: UIStackView,
        topPaddingWithoutBody: CGFloat
    ) {
        let layout = viewModel.makeCollectionViewLayout()
        collectionViewModel = viewModel
        self.topPaddingWithoutBody = topPaddingWithoutBody
        
        layoutReportingCollectionView = LayoutReportingCollectionView(frame: .zero, collectionViewLayout: layout)
        
        // Only the body ever goes in this stack view (the movable footer goes in
        // `scrollingFooterStackView`), so whether there is a body never changes.
        self.bodyStackView = bodyStackView
        hasBody = !bodyStackView.arrangedSubviews.isEmpty
        
        scrollingFooterStackView = UIStackView(
            views: [],
            spacing: .zero,
            alignment: .fill,
            distribution: .fill
        )
        scrollingFooterStackView.accessibilityIdentifier = "gds-screen-collection-scrolling-footer-stack-view"
    }
    
    /// Sets up the collection view once it is in the screen's view hierarchy, then
    /// hands it to the view model.
    func configure(in screen: UIViewController) {
        screenView = screen.view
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
        
        collectionViewModel.collectionViewDidLoad(collectionView)
    }
    
    func layoutScrollingContent() {
        layoutHeaderAndScrollingFooter()
    }
    
    /// Places the movable footer below the collection view's sections.
    func addMovableFooter(_ views: [UIView]) {
        for view in views {
            scrollingFooterStackView.addArrangedSubview(view)
        }
        screenView?.setNeedsLayout()
    }
    
    func removeMovableFooter(_ views: [UIView]) {
        for view in views {
            scrollingFooterStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        screenView?.setNeedsLayout()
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
        // With a body, the body stack view's own margins give the space above it. With
        // no body there's nothing to carry those margins, so the space above the first
        // section comes from the inset instead.
        insets.top = hasBody ? headerHeight : topPaddingWithoutBody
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
