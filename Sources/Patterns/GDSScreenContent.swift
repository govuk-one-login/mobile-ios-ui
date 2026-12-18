import UIKit

/// The scrolling area of a ``GDSScreen``: the view that fills the space above the
/// pinned footer, holds the `body`, and takes the movable footer while the footer is
/// too tall to stay pinned.
///
/// ``GDSScreen`` handles everything that is the same for every screen (the pinned
/// footer, and deciding when the movable footer moves) and talks to its scrolling
/// area only through this protocol, so it doesn't need to know what kind of scrolling
/// area it has.
///
/// Internal: the screen chooses the conforming type itself, once, when it is
/// initialised. The conforming types are ``ScrollingScreenContent`` and
/// ``CollectionScreenContent``.
@MainActor
protocol GDSScreenContent: AnyObject {
    /// The view that fills the space above the pinned footer and does the scrolling.
    var scrollingContentView: UIView { get }
    
    /// The `body` content, built by the screen and handed to the content when it is
    /// created. The content decides where it goes and how it is laid out.
    var bodyStackView: UIStackView { get }
    
    /// The first view in the scrolling area, which receives VoiceOver focus when the
    /// screen appears.
    var firstScrollingContentView: UIView? { get }
    
    /// Sets up the scrolling area once ``scrollingContentView`` is in the screen's view
    /// hierarchy. Called once, from the screen's `viewDidLoad`.
    func configure(in screen: UIViewController)
    
    /// Lays out anything the scrolling area positions itself. Called from the screen's
    /// `viewDidLayoutSubviews`, after the screen has decided where the movable footer
    /// belongs.
    func layoutScrollingContent()
    
    /// Places the movable footer at the end of the scrolling area.
    func addMovableFooter(_ views: [UIView])
    
    /// Removes the movable footer from the scrolling area so it can return to the
    /// pinned footer.
    func removeMovableFooter(_ views: [UIView])
}
