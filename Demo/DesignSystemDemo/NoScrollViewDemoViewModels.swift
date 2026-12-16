import DesignSystem
import UIKit

extension ViewController {
    var gdsCollectionViewScreenViewModel: GDSDemoScreenViewModel {
        let items = (1...30).map { "Item \($0)" }
        return GDSDemoScreenViewModel(
            screenStyle: .top,
            body: [
                GDSTextViewModel(
                    title: "Select an item",
                    titleFont: DesignSystem.Font.Base.title1Bold,
                    alignment: .left
                ),
                GDSTextViewModel(
                    title: "Browse the list below and select the item that applies to you.",
                    titleFont: DesignSystem.Font.Base.body,
                    alignment: .left
                ),
                DemoCollectionViewContentViewModel(items: items)
            ],
            movableFooter: [],
            footer: [
                GDSButtonViewModel(
                    title: "Continue",
                    style: .primary,
                    buttonAction: .action({ }),
                    horizontalPadding: .horizontal(16)
                )
            ]
        )
    }
    
    var gdsBackgroundColorsScreenViewModel: GDSDemoScreenViewModel {
        GDSDemoScreenViewModel(
            screenStyle: .top,
            body: [
                GDSTextViewModel(
                    title: "Background Colors Screen",
                    titleFont: DesignSystem.Font.Base.title1Bold,
                    alignment: .left
                ),
                GDSTextViewModel(
                    title: "This screen demonstrates adding background colors to the main view, and the footer view.",
                    titleFont: DesignSystem.Font.Base.body,
                    alignment: .left
                )
            ],
            movableFooter: [],
            footer: [
                GDSButtonViewModel(
                    title: "Secondary",
                    style: .secondary,
                    buttonAction: .action({ }),
                    horizontalPadding: .horizontal(16)
                ),
                GDSButtonViewModel(
                    title: "Primary",
                    style: .primary,
                    buttonAction: .action({ }),
                    horizontalPadding: .horizontal(16)
                )
            ],
            backgroundColor: .systemTeal,
            footerBackgroundColor: .systemGray
        )
    }
}
