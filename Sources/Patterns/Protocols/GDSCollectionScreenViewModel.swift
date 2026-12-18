import UIKit

/// Conform a ``GDSScreenViewModel`` to this protocol for a screen whose main content is
/// a list. ``GDSScreen`` then uses a collection view as its scrolling area instead of
/// its usual scroll view.
///
/// The collection view behaves exactly as a `UICollectionView` normally does: register
/// cells, and set your own `dataSource` and `delegate`, in
/// ``collectionViewDidLoad(_:)``. Every section and item in it is yours; the screen never
/// adds sections of its own, so index paths are exactly the ones your data source
/// expects. The collection view holds its data source and delegate weakly, so keep
/// them alive, for example as properties of the view model.
///
/// Everything else behaves as it does on any ``GDSScreen``:
/// - `body` content appears above your sections and scrolls with them.
/// - `footer` content is pinned below the scrolling area.
/// - `movableFooter` content is pinned below the scrolling area until it takes up more
///   than a third of the screen (for example at large text sizes); it then moves below
///   your sections and scrolls with them.
///
/// `screenStyle.verticalAlignment` does not apply: content is always top-aligned.
///
/// `screenStyle.defaultVerticalPadding` sets the space around the `body`. With no
/// `body`, its top padding is the space above your first section, so you don't need to
/// add it to your sections yourself.
///
/// The screen manages the collection view's top and bottom `contentInset` (to make room
/// for the body and the scrolling footer). Don't set those yourself.
@MainActor
public protocol GDSCollectionScreenViewModel {
    /// The layout for your sections. Called once, when the screen creates its collection
    /// view. Any layout can be used.
    func makeCollectionViewLayout() -> UICollectionViewLayout
    
    /// Called once the screen's view has loaded and its collection view is in place:
    /// register cells and set `dataSource` and `delegate` here. If you need the
    /// collection view later (for example to reload it), keep a weak reference to it.
    func collectionViewDidLoad(_ collectionView: UICollectionView)
}
