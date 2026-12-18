@testable import DesignSystem
import UIKit

extension GDSScreen {
    /// The screen's scrolling area, when it is a scroll view.
    var scrollingContent: ScrollingScreenContent? {
        content as? ScrollingScreenContent
    }
    
    /// The screen's scrolling area, when it is a collection view.
    var collectionContent: CollectionScreenContent? {
        content as? CollectionScreenContent
    }
}
