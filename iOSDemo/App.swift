import UIKit
import SmartIBANInput
import SmartIBANUIKit

@main final class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication,
        didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = UINavigationController(rootViewController: DemoController())
        self.window = window
        window.makeKeyAndVisible()
        return true
    }
}

final class DemoController: UIViewController {
    private let field = IBANTextField(frame: .zero)
    private let country = UILabel()
    private let status = UILabel()
    private let resultPanel = UIStackView()
    private let outputTitle = UILabel()
    private let output = UILabel()
    private let copyButton = UIButton(type: .system)
    private let stack = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "SmartIBAN"
        view.backgroundColor = .systemGroupedBackground
        let scroll = UIScrollView()
        scroll.keyboardDismissMode = .interactive
        view.addSubview(scroll)
        scroll.addSubview(stack)
        stack.axis = .vertical
        stack.spacing = 8
        scroll.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = scroll.contentLayoutGuide
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -40)
        ])
        func label(_ text: String, _ style: UIFont.TextStyle, _ item: UILabel = UILabel(), in parent: UIStackView? = nil) {
            item.text = text
            item.numberOfLines = 0
            item.font = .preferredFont(forTextStyle: style)
            item.adjustsFontForContentSizeCategory = true
            (parent ?? stack).addArrangedSubview(item)
        }
        let badge = UILabel()
        badge.font = .monospacedSystemFont(ofSize: 13, weight: .semibold)
        badge.textColor = .secondaryLabel
        badge.text = "UIKit"
        navigationItem.leftBarButtonItem = UIBarButtonItem(customView: badge)
        setAppearance(.unspecified)
        label("IBAN prüfen", .title1)
        let card = UIStackView()
        card.axis = .vertical
        card.spacing = 5
        card.backgroundColor = .secondarySystemGroupedBackground
        card.layer.cornerRadius = 14
        card.isLayoutMarginsRelativeArrangement = true
        card.directionalLayoutMargins = .init(top: 10, leading: 10, bottom: 10, trailing: 10)
        stack.addArrangedSubview(card)
        label("", .subheadline, country, in: card)
        field.font = .monospacedSystemFont(ofSize: 17.5, weight: .semibold)
        field.showsSuggestions = true
        field.placeholder = "GB82 WEST …"
        field.accessibilityIdentifier = "iban"
        field.heightAnchor.constraint(greaterThanOrEqualToConstant: 72).isActive = true
        card.addArrangedSubview(field)
        let divider = UIView()
        divider.backgroundColor = .separator
        divider.heightAnchor.constraint(equalToConstant: 1).isActive = true
        card.addArrangedSubview(divider)
        label("", .subheadline, status, in: card)
        let samples = UIStackView()
        samples.spacing = 8
        samples.distribution = .fillEqually
        for (name, value) in [("GB", "GB82WEST12345698765432"), ("DE", "DE89370400440532013000"), ("Fehler", "GB82WEST12345698765433"), ("Leeren", "")] {
            var config = UIButton.Configuration.bordered()
            config.title = name
            let button = UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
                self?.field.resignFirstResponder()
                self?.field.setIBAN(value)
            })
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
            samples.addArrangedSubview(button)
        }

        resultPanel.axis = .vertical
        resultPanel.spacing = 6
        resultPanel.layer.cornerRadius = 14
        resultPanel.isLayoutMarginsRelativeArrangement = true
        resultPanel.directionalLayoutMargins = .init(top: 14, leading: 14, bottom: 14, trailing: 14)
        stack.addArrangedSubview(resultPanel)
        label("Ohne Leerzeichen", .headline, outputTitle, in: resultPanel)
        label("", .body, output, in: resultPanel)
        copyButton.configuration = .filled()
        copyButton.setTitle("IBAN kopieren", for: .normal)
        copyButton.addAction(UIAction { [weak self] _ in
            guard let self, field.editor.status == .valid else { return }
            UIPasteboard.general.string = field.editor.value
            status.text = "IBAN kopiert"
        }, for: .touchUpInside)
        copyButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true
        output.font = .monospacedSystemFont(ofSize: 16, weight: .regular)
        stack.addArrangedSubview(copyButton)
        stack.addArrangedSubview(samples)
        field.onStateChange = { [weak self] state in self?.update(state) }
        update(field.editor)
    }

    private func setAppearance(_ style: UIUserInterfaceStyle) {
        navigationController?.overrideUserInterfaceStyle = style
        let modes: [(String, UIUserInterfaceStyle)] = [("System", .unspecified), ("Hell", .light), ("Dunkel", .dark)]
        let menu = UIMenu(children: modes.map { name, mode in
            UIAction(title: name, state: mode == style ? .on : .off) { [weak self] _ in
                self?.setAppearance(mode)
            }
        })
        let symbol = style == .light ? "sun.max" : style == .dark ? "moon" : "circle.lefthalf.filled"
        let button = UIBarButtonItem(image: UIImage(systemName: symbol), menu: menu)
        button.accessibilityLabel = "Darstellung"
        navigationItem.rightBarButtonItem = button
    }

    private func update(_ state: IBANEditor) {
        country.text = state.heading
        status.text = state.germanHint
        let valid = state.status == .valid
        let tint = state.status.demoTint
        field.backgroundColor = tint
        resultPanel.backgroundColor = tint ?? .secondarySystemBackground
        outputTitle.text = state.resultHeading
        output.text = state.value.isEmpty ? "—" : state.value
        copyButton.isEnabled = valid
    }
}
