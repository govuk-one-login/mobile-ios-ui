import UIKit

/// The scrolling area of a ``GDSScreen`` whose view model is not a
/// ``GDSCollectionScreenViewModel``: a scroll view holding the screen's `body`, and the
/// movable footer below it while the footer is in the scrolling area.
@MainActor
final class ScrollingScreenContent: GDSScreenContent {
    let scrollView: UIScrollView
    
    /// Fills at least the height of the scroll view, positioning ``bodyStackView``
    /// according to the screen style's vertical alignment.
    let outerStackView: UIStackView
    
    /// The `body` content, followed by the movable footer while it's in the scrolling
    /// area.
    let bodyStackView: UIStackView
    
    var scrollingContentView: UIView {
        scrollView
    }
    
    var firstScrollingContentView: UIView? {
        bodyStackView.arrangedSubviews.first
    }
    
    init(bodyStackView: UIStackView, screenStyle: GDSScreenStyle) {
        self.bodyStackView = bodyStackView
        
        var outerSubviews = [
            bodyStackView,
            UIView()
        ]
        if screenStyle.verticalAlignment == .center {
            outerSubviews.insert(UIView(), at: .zero)
        }
        outerStackView = UIStackView(
            views: outerSubviews,
            spacing: .zero,
            distribution: .equalSpacing
        )
        outerStackView.accessibilityIdentifier = "gds-screen-outer-stack-view"
        
        scrollView = UIScrollView()
        scrollView.addSubview(outerStackView)
        outerStackView.bindToSuperviewEdges()
        scrollView.accessibilityIdentifier = "gds-screen-scrollview"
    }
    
    func configure(in _: UIViewController) {
        NSLayoutConstraint.activate([
            outerStackView.heightAnchor.constraint(
                greaterThanOrEqualTo: scrollView.heightAnchor
            ),
            outerStackView.widthAnchor.constraint(
                equalTo: scrollView.widthAnchor
            )
        ])
    }
    
    func layoutScrollingContent() {
        // Auto Layout positions everything in the scroll view.
    }
    
    func addMovableFooter(_ views: [UIView]) {
        for view in views {
            bodyStackView.addArrangedSubview(view)
        }
    }
    
    func removeMovableFooter(_ views: [UIView]) {
        for view in views {
            bodyStackView.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
    }
}
