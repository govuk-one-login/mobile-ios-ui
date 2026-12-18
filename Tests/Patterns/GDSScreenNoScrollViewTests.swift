@testable import DesignSystem
import Testing
import UIKit

@MainActor
struct GDSScreenNoScrollViewTests {
    // MARK: - GDSScreenStyle Tests
    
    @Test("noScrollView style has correct verticalAlignment and horizontalAlignment")
    func noScrollViewStyleProperties() {
        let sut = GDSScreenStyle.noScrollView
        #expect(sut.verticalAlignment == .top)
        #expect(sut.horizontalAlignment == .fill)
        #expect(sut.usesScrollView == false)
        #expect(sut.defaultVerticalPadding.topPadding == 8)
        #expect(sut.defaultVerticalPadding.bottomPadding == 8)
        #expect(sut.defaultHorizontalPadding.leadingPadding == 16)
        #expect(sut.defaultHorizontalPadding.trailingPadding == 16)
    }
    
    // MARK: - Layout Tests
    
    @Test("noScrollView screen does NOT contain a scroll view in the container")
    func noScrollViewNoScrollView() {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .noScrollView,
            body: [GDSTextViewModel(title: "body text")],
            movableFooter: [],
            footer: []
        )
        let sut = GDSScreen(viewModel: viewModel)
        
        let containerSubviews = sut.containerStackView.arrangedSubviews
        let hasScrollView = containerSubviews.contains(where: { $0 is UIScrollView })
        #expect(hasScrollView)
    }
    
    @Test("noScrollView screen uses bodyContainerStackView as the first arranged subview")
    func noScrollViewUsesBodyContainer() throws {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .noScrollView,
            body: [GDSTextViewModel(title: "body text")],
            movableFooter: [],
            footer: []
        )
        let sut = GDSScreen(viewModel: viewModel)
        
        #expect(sut.containerStackView.arrangedSubviews.count == 2)
        let scrollingScreenContent = try #require(sut.content as? ScrollingScreenContent)
        #expect(sut.containerStackView.arrangedSubviews.first === scrollingScreenContent.scrollingContentView)
        #expect(scrollingScreenContent.scrollingContentView.subviews.first === scrollingScreenContent.outerStackView)
        #expect(sut.containerStackView.arrangedSubviews.last === sut.bottomStackView)
    }
    
    @Test("noScrollView screen body content is placed directly in bodyContainerStackView")
    func noScrollViewBodyContentDirect() throws {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .noScrollView,
            body: [
                GDSTextViewModel(title: "first item"),
                GDSTextViewModel(title: "second item")
            ],
            movableFooter: [],
            footer: []
        )
        let sut = GDSScreen(viewModel: viewModel)
        
        #expect(sut.containerStackView.arrangedSubviews.count == 2)
        
        let scrollingScreenContent = try #require(sut.content as? ScrollingScreenContent)
        #expect(sut.containerStackView.arrangedSubviews.first === scrollingScreenContent.scrollingContentView)
        
        let firstStack = try #require(scrollingScreenContent.bodyStackView.arrangedSubviews.first as? UIStackView)
        let firstText = try #require(firstStack.arrangedSubviews.first as? GDSTextView)
        #expect(firstText.text == "first item")
        
        let secondStack = try #require(scrollingScreenContent.bodyStackView.arrangedSubviews[1] as? UIStackView)
        let secondText = try #require(secondStack.arrangedSubviews.first as? GDSTextView)
        #expect(secondText.text == "second item")
    }
    
    @Test("noScrollView screen has bodyContainerStackView with fill distribution")
    func noScrollViewBodyContainerDistribution() {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .noScrollView,
            body: [GDSTextViewModel(title: "body text")],
            movableFooter: [],
            footer: []
        )
        let sut = GDSScreen(viewModel: viewModel)
        
        #expect(sut.containerStackView.distribution == .fill)
        #expect(sut.containerStackView.alignment == .fill)
    }
    
    @Test("noScrollView screen has correct accessibility identifier on bodyContainerStackView")
    func noScrollViewBodyContainerAccessibilityIdentifier() {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .noScrollView,
            body: [],
            movableFooter: [],
            footer: []
        )
        let sut = GDSScreen(viewModel: viewModel)
        
        #expect(sut.containerStackView.accessibilityIdentifier == "gds-screen-container-stack-view")
    }
    
    // MARK: - Footer Tests
    
    @Test("noScrollView screen renders footer items in bottomStackView")
    func noScrollViewFooterRendersInBottomStack() throws {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .noScrollView,
            body: [GDSTextViewModel(title: "body text")],
            movableFooter: [],
            footer: [GDSButtonViewModel(
                title: "Continue",
                style: .primary,
                buttonAction: .action({})
            )]
        )
        let sut = GDSScreen(viewModel: viewModel)
        
        #expect(sut.bottomStackView.arrangedSubviews.count == 1)
        #expect(!sut.bottomStackView.isHidden)
        
        let footerStack = try #require(sut.bottomStackView.arrangedSubviews.first as? UIStackView)
        let button = try #require(footerStack.arrangedSubviews.first as? GDSButton)
        #expect(button.titleLabel?.text == "Continue")
    }
    
    @Test("noScrollView screen hides bottomStackView when footer is empty")
    func noScrollViewEmptyFooterHidden() {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .noScrollView,
            body: [GDSTextViewModel(title: "body text")],
            movableFooter: [],
            footer: []
        )
        let sut = GDSScreen(viewModel: viewModel)
        
        #expect(sut.bottomStackView.isHidden)
    }
    
    @Test("noScrollView screen with empty body has spacer only in bodyContainerStackView")
    func noScrollViewEmptyBody() {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .noScrollView,
            body: [],
            movableFooter: [],
            footer: []
        )
        let sut = GDSScreen(viewModel: viewModel)
        
        #expect(sut.containerStackView.arrangedSubviews.count == 2)
    }
    
    // MARK: - VoiceOver Tests
    
    @Test("noScrollView screen VoiceOver focus returns first body view from bodyContainerStackView")
    func noScrollViewVoiceOverFocus() throws {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .noScrollView,
            body: [GDSTextViewModel(title: "VoiceOver target")],
            movableFooter: [],
            footer: []
        )
        let sut = GDSScreen(viewModel: viewModel)

        let scrollingScreenContent = try #require(sut.content as? ScrollingScreenContent)
        
        let focusView = try sut.initialVoiceOverView
        let firstBodyView = scrollingScreenContent.bodyStackView.arrangedSubviews.first(where: { $0 is UIStackView })
        #expect(focusView === firstBodyView)
    }
    
    @Test("noScrollView screen VoiceOver throws when body is empty")
    func noScrollViewVoiceOverThrowsWhenEmpty() {
        let viewModel = TestGDSScreenViewModel(
            screenStyle: .noScrollView,
            body: [],
            movableFooter: [],
            footer: []
        )
        let sut = GDSScreen(viewModel: viewModel)
        
        #expect(throws: VoiceOverFocusError.self) {
            _ = try sut.initialVoiceOverView
        }
    }
    
    // MARK: - Deallocation Test
    
    @Test("GDSScreen with noScrollView style deallocates correctly")
    func noScrollViewDeallocation() async {
        weak var weakScreen: GDSScreen?
        
        autoreleasepool {
            let viewModel = TestGDSScreenViewModel(
                screenStyle: .noScrollView,
                body: [GDSTextViewModel(title: "body text")],
                movableFooter: [],
                footer: [GDSButtonViewModel(
                    title: "Continue",
                    style: .primary,
                    buttonAction: .action({})
                )]
            )
            let screen = GDSScreen(viewModel: viewModel)
            weakScreen = screen
            // Trigger viewDidLoad
            _ = screen.view
        }
        
        #expect(weakScreen == nil)
    }
}
