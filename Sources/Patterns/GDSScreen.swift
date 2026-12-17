import UIKit

protocol GDSScreenProtocol<ViewModel> {
    associatedtype ViewModel
    var viewModel: ViewModel { get }
}

open class GDSScreen: BaseScreen, VoiceOverFocus, @MainActor GDSScreenProtocol {
    public let viewModel: GDSScreenViewModel

    public var initialVoiceOverView: UIView {
        get throws {
            guard let firstView = firstScrollingContentView else {
                throw VoiceOverFocusError.notAvailable
            }
            return firstView
        }
    }
    
    /// The collection view and the body and footer laid out around it, when the view
    /// model is a ``GDSCollectionScreenViewModel``.
    private(set) lazy var collectionContent: CollectionScreenContent? = {
        guard let collectionViewModel = viewModel as? GDSCollectionScreenViewModel & GDSScreenViewModel else {
            return nil
        }
        return CollectionScreenContent(
            viewModel: collectionViewModel,
            bodyViews: collectionViewModel.body.map { configureAsStackView($0) }
        )
    }()
    
    /// Directs keyboard / Full Keyboard Access focus as it enters this screen when
    /// the view model conforms to ``KeyboardFocus`` and names a view that exists in
    /// the hierarchy. Falls back to the system's default focus order otherwise.
    open override var preferredFocusEnvironments: [UIFocusEnvironment] {
        guard let focusProviding = viewModel as? KeyboardFocus,
              let identifier = focusProviding.preferredFocusAccessibilityIdentifier,
              let focusTarget = view.firstSubview(withAccessibilityIdentifier: identifier) else {
            return super.preferredFocusEnvironments
        }
        return [focusTarget]
    }
    
    private(set) lazy var containerStackView: UIStackView = {
        let result = UIStackView(
            views: [
                scrollingContentView,
                bottomStackView
            ],
            spacing: .zero,
            distribution: .fill
        )
        result.accessibilityIdentifier = "gds-screen-container-stack-view"
        return result
    }()
    
    private(set) lazy var scrollView: UIScrollView = {
        let result = UIScrollView()
        result.addSubview(scrollViewOuterStackView)
        scrollViewOuterStackView.bindToSuperviewEdges()
        result.accessibilityIdentifier = "gds-screen-scrollview"
        return result
    }()
    
    private(set) lazy var scrollViewOuterStackView: UIStackView = {
        var subviews = [
            scrollViewInnerStackView,
            UIView()
        ]
        if viewModel.screenStyle.verticalAlignment == .center {
            subviews.insert(UIView(), at: .zero)
        }
        let result = UIStackView(
            views: subviews,
            spacing: .zero,
            distribution: .equalSpacing
        )
        result.accessibilityIdentifier = "gds-screen-outer-stack-view"
        return result
    }()
    
    public private(set) lazy var scrollViewInnerStackView: UIStackView = {
        let result = UIStackView(
            views: viewModel.body.map { configureAsStackView($0) },
            spacing: .zero,
            alignment: viewModel.screenStyle.horizontalAlignment,
            distribution: .equalSpacing
        )
        result.isLayoutMarginsRelativeArrangement = true
        result.directionalLayoutMargins.bottom = DesignSystem.Spacing.small
        result.accessibilityIdentifier = "gds-screen-inner-stack-view"
        return result
    }()
    
    private(set) lazy var bottomStackView: UIStackView = {
        let footerContent = movableFooterViews + viewModel.footer.map { configureAsStackView($0) }
        let result = UIStackView(
            views: footerContent,
            spacing: .zero,
            distribution: .fill
        )
        result.isLayoutMarginsRelativeArrangement = true
        result.directionalLayoutMargins.bottom = DesignSystem.Spacing.default
        result.isHidden = footerContent.isEmpty
        result.accessibilityIdentifier = "gds-screen-bottom-stack-view"
        result.backgroundColor = viewModel.footerBackgroundColor
        return result
    }()
    
    private(set) lazy var movableFooterViews: [UIView] = {
        viewModel.movableFooter.map { configureAsStackView($0) }
    }()
    
    private(set) var isMovableFooterInScrollView = false
    
    public init(
        viewModel: GDSScreenViewModel
    ) {
        self.viewModel = viewModel
        super.init(
            viewModel: viewModel as? BaseViewModel,
            bundle: Bundle.module
        )
    }
    
    open override func viewDidLoad() {
        super.viewDidLoad()
        setup()
    }
    
    open override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Decides whether the movable footer belongs in the scrolling area, before
        // the collection view's header and footer are placed.
        checkBottomStackHeight()
        collectionContent?.layoutHeaderAndScrollingFooter()
    }
    
    open override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard previousTraitCollection?.preferredContentSizeCategory
                != traitCollection.preferredContentSizeCategory,
              isViewLoaded else { return }
        // Dynamic Type re-renders the text in place but leaves each view's cached
        // intrinsic size untouched, so frames lag behind the text (labels overflow
        // their frames, spacing stays fixed, and views overlap until something
        // forces a fresh measurement, e.g. being re-parented). Force re-measurement.
        containerStackView.invalidateIntrinsicContentSizeRecursively()
        view.setNeedsLayout()
    }
    
    private func setup() {
        view.addSubview(containerStackView)
        containerStackView.bindToSuperviewSafeArea(ignoringEdges: viewModel.safeAreaEdgesToIgnore)
        view.backgroundColor = viewModel.backgroundColor
        configureScrollingContent()
    }
    
    private func addRelativeViewConstraints() {
        NSLayoutConstraint.activate([
            scrollViewOuterStackView.heightAnchor.constraint(
                greaterThanOrEqualTo: scrollView.heightAnchor
            ),
            scrollViewOuterStackView.widthAnchor.constraint(
                equalTo: scrollView.widthAnchor
            )
        ])
    }
    
    /// The intrinsic height the movable footer will occupy at the given width
    /// and the current Dynamic Type size.
    ///
    /// Measured with `systemLayoutSizeFitting` rather than read from `frame` so the
    /// value is independent of which container the footer currently lives in. Falls
    /// back to summed frame heights when `width` is non-positive (pre-layout /
    /// degenerate state), as a best-effort estimate until the next layout pass.
    func movableFooterViewsHeight(forWidth width: CGFloat) -> CGFloat {
        guard width > 0 else {
            return movableFooterViews
                .map(\.frame.height)
                .reduce(.zero, +)
        }
        return movableFooterViews
            .map { view in
                view.systemLayoutSizeFitting(
                    CGSize(
                        width: width,
                        height: UIView.layoutFittingCompressedSize.height
                    ),
                    withHorizontalFittingPriority: .required,
                    verticalFittingPriority: .fittingSizeLevel
                ).height
            }
            .reduce(.zero, +)
    }
    
    /// Height of the non-movable footer content, plus the stack's bottom margin, at
    /// the given width.
    ///
    /// The bottom margin is computed rather than read from `directionalLayoutMargins`:
    /// UIKit only folds the bottom safe-area inset into that value after the first
    /// layout, so reading it back under-measured the footer by the inset on the first
    /// pass. The inset applies when the container extends under the bottom safe area
    /// (footer background colour set).
    func fixedFooterHeight(forWidth width: CGFloat) -> CGFloat {
        let fixedViews = bottomStackView.arrangedSubviews.filter { !movableFooterViews.contains($0) }
        guard !fixedViews.isEmpty else { return .zero }
        let contentHeight = fixedViews
            .map { view in
                view.systemLayoutSizeFitting(
                    CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
                    withHorizontalFittingPriority: .required,
                    verticalFittingPriority: .fittingSizeLevel
                ).height
            }
            .reduce(.zero, +)
        let safeAreaBottom = viewModel.safeAreaEdgesToIgnore.contains(.bottom)
            ? view.safeAreaInsets.bottom
            : .zero
        return contentHeight + DesignSystem.Spacing.default + safeAreaBottom
    }
    
    private func checkBottomStackHeight() {
        // The threshold applies to the whole footer (fixed + movable content, plus
        // the stack's bottom margin), since that is what occupies the screen. Only
        // the movable part is relocated when it is exceeded.
        // Read the container size once and fold the guards together. We still
        // bail when there is no usable height (pre-layout) since the threshold is
        // derived from it. The width is passed through to the measurement helper,
        // which falls back to summed frame heights as a best-effort estimate if
        // the width is not yet resolved; the next layout pass recalculates.
        let size = containerStackView.bounds.size
        guard size.height > 0 else { return }

        // A third of the full view height, not of the container: the container is
        // inset by the top safe area (status bar / navigation), which the footer
        // doesn't compete with for space.
        let threshold = view.bounds.height / 3
        // Measure the footer the same way in both branches so the move-out and
        // move-back decisions are symmetric. Previously each branch measured a
        // different thing (the bottom stack's frame height on the way out, that
        // plus the footer's height on the way back), in different layout contexts.
        // That meant a change which grew the footer past the threshold (e.g.
        // larger Dynamic Type) could not always be reversed when it shrank back,
        // stranding the footer in the scroll view.
        let footerHeight = movableFooterViewsHeight(forWidth: size.width)
            + fixedFooterHeight(forWidth: size.width)

        if !isMovableFooterInScrollView, footerHeight > threshold {
            movableFooterToScrollView()
        } else if isMovableFooterInScrollView, threshold > footerHeight {
            movableFooterToBottomStackView()
        }
    }
    
    func movableFooterToScrollView() {
        // remove only the movable footer views from the bottom stack (any fixed footer content stays pinned)
        for view in movableFooterViews {
            bottomStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        
        // add to scroll view
        addMovableFooterToScrollingContent(movableFooterViews)
        
        // Collapse bottom stack if it's empty, so it stops occupying height under the
        // container. Leaving it visible-but-empty makes the "should the footer
        // return?" check over-report the pinned height, and can strand the footer
        // in scroll view.
        bottomStackView.isHidden = bottomStackView.arrangedSubviews.isEmpty
        
        isMovableFooterInScrollView = true
    }
    
    func movableFooterToBottomStackView() {
        // remove from scroll view
        removeMovableFooterFromScrollingContent(movableFooterViews)
        
        // add to stack
        for view in movableFooterViews.reversed() {
            bottomStackView.insertArrangedSubview(view, at: .zero)
        }
        
        // The stack now has content again, so make sure it is visible.
        bottomStackView.isHidden = bottomStackView.arrangedSubviews.isEmpty
        
        // No explicit layoutIfNeeded(): we've already mutated the arranged
        // subviews, so the layout is invalidated. Manually calling
        // layoutIfNeeded() only causes re-entry in this cycle, since this runs
        // synchronously from viewDidLayoutSubviews. UIKit will render on the
        // next pass.
        isMovableFooterInScrollView = false
    }
    
    func configureAsStackView(_ view: any ContentViewModel) -> UIStackView {
        // Content that opts into hugging its intrinsic width (e.g. an outline
        // button) must not have both horizontal edges pinned by the wrapper stack,
        // otherwise it would be stretched to fill. Use its preferred alignment
        // instead of `.fill` in that case. All other content keeps `.fill`, so
        // existing layouts are unchanged.
        let alignment: UIStackView.Alignment
        if let fillProviding = view as? ContentFillProviding,
           fillProviding.hugsContentWidth {
            alignment = fillProviding.contentFillAlignment
        } else {
            alignment = .fill
        }
        let stackView = UIStackView(
            views: view.createUIView(),
            spacing: .zero,
            alignment: alignment,
            distribution: .fill
        )
        stackView.isLayoutMarginsRelativeArrangement = true
        stackView.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: view.verticalPadding?.topPadding ?? viewModel.screenStyle.defaultVerticalPadding.topPadding,
            leading: view.horizontalPadding?.leadingPadding ?? viewModel.screenStyle.defaultHorizontalPadding.leadingPadding,
            bottom: view.verticalPadding?.bottomPadding ?? viewModel.screenStyle.defaultVerticalPadding.bottomPadding,
            trailing: view.horizontalPadding?.trailingPadding ?? viewModel.screenStyle.defaultHorizontalPadding.trailingPadding
        )
        return stackView
    }
}

// MARK: - Scrolling area

// A scroll view holding the body, or a collection view when the view model is a
// `GDSCollectionScreenViewModel`. The footer handling around it is the same either way.
extension GDSScreen {
    /// The screen's list, when its view model is a ``GDSCollectionScreenViewModel``;
    /// `nil` otherwise. Set up in ``GDSCollectionScreenViewModel/collectionViewDidLoad(_:)``.
    public var collectionView: UICollectionView? {
        collectionContent?.collectionView
    }
    
    /// The view that fills the space above the pinned footer and does the scrolling.
    var scrollingContentView: UIView {
        collectionContent?.collectionView ?? scrollView
    }
    
    /// The first view in the scrolling area, which receives VoiceOver focus when
    /// the screen appears.
    var firstScrollingContentView: UIView? {
        if let collectionContent {
            return collectionContent.firstView
        }
        return scrollViewInnerStackView.arrangedSubviews.first
    }
    
    /// Sets up the scrolling area once it is in the view hierarchy.
    func configureScrollingContent() {
        guard let collectionContent,
              let collectionViewModel = viewModel as? GDSCollectionScreenViewModel else {
            addRelativeViewConstraints()
            return
        }
        collectionContent.install(in: self)
        collectionViewModel.collectionViewDidLoad(collectionContent.collectionView)
    }
    
    /// Places the movable footer at the end of the scrolling area: after the body, or
    /// below a collection view's sections.
    func addMovableFooterToScrollingContent(_ views: [UIView]) {
        if let collectionContent {
            collectionContent.addMovableFooter(views)
            view.setNeedsLayout()
            return
        }
        for view in views {
            scrollViewInnerStackView.addArrangedSubview(view)
        }
    }
    
    /// Removes the movable footer from the scrolling area so it can return to the
    /// pinned footer.
    func removeMovableFooterFromScrollingContent(_ views: [UIView]) {
        if let collectionContent {
            collectionContent.removeMovableFooter(views)
            view.setNeedsLayout()
            return
        }
        for view in views {
            scrollViewInnerStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
    }
}
