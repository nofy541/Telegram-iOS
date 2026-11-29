import Foundation
import UIKit
import AsyncDisplayKit
import Display
import TelegramCore
import TelegramPresentationData
import AccountContext
import SwiftSignalKit
import TelegramUIPreferences

enum VantagramPreviewKind {
    case bubbles, fonts, chatList, gestures, deleted, animation

    var title: String {
        switch self {
        case .bubbles: return "Сообщения"
        case .fonts: return "Шрифты"
        case .chatList: return "Список чатов"
        case .gestures: return "Жесты"
        case .deleted: return "Удалённые сообщения"
        case .animation: return "Скорость анимаций"
        }
    }

    var requiresRestart: Bool {
        switch self {
        case .bubbles, .fonts, .chatList, .gestures: return true
        case .deleted, .animation: return false
        }
    }
}

private final class VantagramPreviewBubble: UIView {
    private let background = UIImageView()
    let textLabel = UILabel()
    private let timeLabel = UILabel()
    private let statusIcon = UIImageView()
    private let content = UIStackView()
    let incoming: Bool

    init(incoming: Bool, text: String) {
        self.incoming = incoming
        super.init(frame: .zero)
        self.addSubview(self.background)
        self.content.axis = .vertical
        self.content.spacing = 6.0
        self.content.translatesAutoresizingMaskIntoConstraints = false
        self.textLabel.text = text
        self.textLabel.numberOfLines = 0
        self.textLabel.adjustsFontForContentSizeCategory = true
        self.timeLabel.text = "19:41"
        self.timeLabel.font = UIFont.preferredFont(forTextStyle: .caption2)
        self.timeLabel.adjustsFontForContentSizeCategory = true
        self.statusIcon.contentMode = .scaleAspectFit
        let status = UIStackView(arrangedSubviews: [UIView(), self.statusIcon, self.timeLabel])
        status.spacing = 4.0
        self.content.addArrangedSubview(self.textLabel)
        self.content.addArrangedSubview(status)
        self.addSubview(self.content)
        NSLayoutConstraint.activate([
            self.content.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 16.0),
            self.content.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -16.0),
            self.content.topAnchor.constraint(equalTo: self.topAnchor, constant: 12.0),
            self.content.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -12.0),
            self.statusIcon.widthAnchor.constraint(equalToConstant: 14.0),
            self.statusIcon.heightAnchor.constraint(equalToConstant: 14.0)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(presentationData: PresentationData, themeCorners: PresentationChatBubbleCorners, draft: VantagramDesignDraft, deletedIcon: String? = nil, showSeconds: Bool = false) {
        let colors = self.incoming ? presentationData.theme.chat.message.incoming : presentationData.theme.chat.message.outgoing
        let bubbleColors = colors.bubble.withoutWallpaper
        let radius = draft.bubbleRadius < 0.0 ? themeCorners.mainRadius : CGFloat(draft.bubbleRadius)
        self.background.image = messageBubbleImage(
            maxCornerRadius: radius,
            minCornerRadius: min(radius, themeCorners.auxiliaryRadius),
            incoming: self.incoming,
            fillColor: bubbleColors.fill.first ?? presentationData.theme.list.itemBlocksBackgroundColor,
            strokeColor: bubbleColors.stroke,
            neighbors: draft.bubbleNoTails ? .extracted : .none,
            shadow: nil,
            wallpaper: presentationData.chatWallpaper,
            knockout: false
        )
        let font = UIFont.systemFont(ofSize: presentationData.chatFontSize.baseDisplaySize)
        let design = draft.messageFont == "inherit" ? draft.interfaceFont : draft.messageFont
        self.textLabel.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: VantagramUI.applyFontDesign(font, design: design))
        self.textLabel.textColor = colors.primaryTextColor
        self.timeLabel.textColor = colors.secondaryTextColor
        self.timeLabel.text = showSeconds ? "19:41:08" : "19:41"
        self.statusIcon.image = deletedIcon.flatMap { UIImage(systemName: $0) }
        self.statusIcon.tintColor = colors.secondaryTextColor
        self.statusIcon.isHidden = deletedIcon == nil
        self.setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.background.frame = self.bounds
    }
}

private final class VantagramPreviewChatRow: UIView {
    private let avatar = UIImageView(image: UIImage(systemName: "person.fill"))
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private var avatarWidth: NSLayoutConstraint!
    private var topInset: NSLayoutConstraint!
    private var bottomInset: NSLayoutConstraint!

    init(title: String, subtitle: String) {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 12.0
        stack.translatesAutoresizingMaskIntoConstraints = false
        super.init(frame: .zero)
        self.avatar.translatesAutoresizingMaskIntoConstraints = false
        self.avatarWidth = self.avatar.widthAnchor.constraint(equalToConstant: 50.0)
        self.topInset = stack.topAnchor.constraint(equalTo: self.topAnchor, constant: 8.0)
        self.bottomInset = stack.bottomAnchor.constraint(equalTo: self.bottomAnchor, constant: -8.0)
        self.avatar.contentMode = .center
        self.avatar.clipsToBounds = true
        self.titleLabel.text = title
        self.subtitleLabel.text = subtitle
        self.titleLabel.numberOfLines = 0
        self.subtitleLabel.numberOfLines = 0
        self.titleLabel.adjustsFontForContentSizeCategory = true
        self.subtitleLabel.adjustsFontForContentSizeCategory = true
        let text = UIStackView(arrangedSubviews: [self.titleLabel, self.subtitleLabel])
        text.axis = .vertical
        text.spacing = 3.0
        stack.addArrangedSubview(self.avatar)
        stack.addArrangedSubview(text)
        self.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 12.0),
            stack.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -12.0),
            self.topInset, self.bottomInset, self.avatarWidth,
            self.avatar.heightAnchor.constraint(equalTo: self.avatar.widthAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(theme: PresentationTheme, baseFontSize: CGFloat, draft: VantagramDesignDraft) {
        let size = floor(min(60.0, floor(baseFontSize * 60.0 / 17.0)) * CGFloat(draft.listAvatarScale))
        self.avatarWidth.constant = size
        self.avatar.layer.cornerRadius = size * CGFloat(draft.avatarRadius)
        self.avatar.backgroundColor = theme.list.itemAccentColor.withAlphaComponent(0.15)
        self.avatar.tintColor = theme.list.itemAccentColor
        self.topInset.constant = CGFloat(draft.listRowPadding) * baseFontSize / 17.0
        self.bottomInset.constant = -self.topInset.constant
        self.titleLabel.font = UIFontMetrics(forTextStyle: .body).scaledFont(for: VantagramUI.applyFontDesign(UIFont.systemFont(ofSize: baseFontSize, weight: .semibold), design: draft.interfaceFont))
        self.subtitleLabel.font = UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: VantagramUI.applyFontDesign(UIFont.systemFont(ofSize: max(11.0, baseFontSize - 2.0)), design: draft.interfaceFont))
        self.titleLabel.textColor = theme.list.itemPrimaryTextColor
        self.subtitleLabel.textColor = theme.list.itemSecondaryTextColor
    }
}

private final class VantagramPreviewView: UIView {
    private let kind: VantagramPreviewKind
    private var presentationData: PresentationData
    private var themeCorners = PresentationChatBubbleCorners(mainRadius: 16.0, auxiliaryRadius: 8.0, mergeBubbleCorners: true)
    private var draft = VantagramDesignDraft(defaults: .standard)
    private var deletedIcon = VantagramGhost.deletedIcon
    private var deletedAlpha = VantagramGhost.deletedAlpha
    private var animationFactor = VantagramAnimation.factor
    private var doubleTapAction = VantagramUI.doubleTapAction
    private var hiddenActions = ["hideMute", "hidePin", "hideArchive", "hideDelete"].filter { VantagramUI.gestureFlag($0) }
    private let scrollView = UIScrollView()
    private let previewScrollView = UIScrollView()
    private let stack = UIStackView()
    private let preview = UIStackView()
    private let controls = UIStackView()
    private let feedback = UILabel()
    private let feedbackSymbol = UIImageView()
    private let applicationStatus = UILabel()
    private let restartButton = UIButton(type: .system)
    private let saveButton = UIButton(type: .system)
    private let swipeActions = UIStackView()
    private let incoming = VantagramPreviewBubble(incoming: true, text: "Привет! Посмотрим, как выглядит переписка?")
    private let outgoing = VantagramPreviewBubble(incoming: false, text: "Да, изменения сразу видны здесь.")
    private var chatRows: [VantagramPreviewChatRow] = []
    private var fontButtons: [(UIButton, String)] = []
    private var actionButtons: [(UIButton, String)] = []
    private var iconButtons: [(UIButton, String)] = []
    private let themedLabels = NSHashTable<UILabel>.weakObjects()
    private var fontTarget = 0
    private var changed = false
    private var animation: UIViewPropertyAnimator?
    private let didSave: () -> Void

    init(presentationData: PresentationData, kind: VantagramPreviewKind, didSave: @escaping () -> Void) {
        self.presentationData = presentationData
        self.kind = kind
        self.didSave = didSave
        super.init(frame: .zero)
        self.scrollView.translatesAutoresizingMaskIntoConstraints = false
        self.scrollView.alwaysBounceVertical = true
        self.scrollView.contentInsetAdjustmentBehavior = .never
        self.previewScrollView.translatesAutoresizingMaskIntoConstraints = false
        self.previewScrollView.contentInsetAdjustmentBehavior = .never
        self.stack.axis = .vertical
        self.stack.spacing = 20.0
        self.stack.translatesAutoresizingMaskIntoConstraints = false
        self.addSubview(self.scrollView)
        self.addSubview(self.previewScrollView)
        self.scrollView.addSubview(self.stack)
        self.preview.translatesAutoresizingMaskIntoConstraints = false
        self.previewScrollView.addSubview(self.preview)
        NSLayoutConstraint.activate([
            self.previewScrollView.topAnchor.constraint(equalTo: self.topAnchor, constant: 12.0),
            self.previewScrollView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 16.0),
            self.previewScrollView.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -16.0),
            self.previewScrollView.heightAnchor.constraint(equalTo: self.heightAnchor, multiplier: 0.43),
            self.preview.topAnchor.constraint(equalTo: self.previewScrollView.contentLayoutGuide.topAnchor),
            self.preview.bottomAnchor.constraint(equalTo: self.previewScrollView.contentLayoutGuide.bottomAnchor),
            self.preview.leadingAnchor.constraint(equalTo: self.previewScrollView.frameLayoutGuide.leadingAnchor),
            self.preview.trailingAnchor.constraint(equalTo: self.previewScrollView.frameLayoutGuide.trailingAnchor),
            self.scrollView.topAnchor.constraint(equalTo: self.previewScrollView.bottomAnchor, constant: 12.0),
            self.scrollView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
            self.scrollView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            self.scrollView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
            self.stack.topAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.topAnchor, constant: 4.0),
            self.stack.bottomAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.bottomAnchor, constant: -24.0),
            self.stack.leadingAnchor.constraint(equalTo: self.scrollView.frameLayoutGuide.leadingAnchor, constant: 16.0),
            self.stack.trailingAnchor.constraint(equalTo: self.scrollView.frameLayoutGuide.trailingAnchor, constant: -16.0)
        ])
        self.preview.axis = .vertical
        self.preview.spacing = 12.0
        self.preview.isLayoutMarginsRelativeArrangement = true
        self.preview.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 16.0, leading: 12.0, bottom: 16.0, trailing: 12.0)
        self.preview.layer.cornerRadius = 16.0
        self.preview.addArrangedSubview(self.label("ПРЕДПРОСМОТР", style: .caption1))
        if kind == .chatList || kind == .fonts {
            let samples = kind == .fonts ? [("Анна", "Увидимся вечером")] : [("Анна", "Увидимся вечером"), ("Команда", "Макет готов к просмотру"), ("Дмитрий", "Фото отправлено")]
            for item in samples {
                let row = VantagramPreviewChatRow(title: item.0, subtitle: item.1)
                self.chatRows.append(row)
                self.preview.addArrangedSubview(row)
            }
        }
        if kind != .chatList {
            self.addBubble(self.incoming, incoming: true)
            self.addBubble(self.outgoing, incoming: false)
        }
        self.feedback.numberOfLines = 0
        self.feedback.font = UIFont.preferredFont(forTextStyle: .footnote)
        self.feedback.adjustsFontForContentSizeCategory = true
        self.feedbackSymbol.contentMode = .scaleAspectFit
        self.feedbackSymbol.isHidden = true
        self.feedbackSymbol.widthAnchor.constraint(equalToConstant: 24.0).isActive = true
        self.feedbackSymbol.heightAnchor.constraint(equalToConstant: 24.0).isActive = true
        let feedbackRow = UIStackView(arrangedSubviews: [self.feedbackSymbol, self.feedback])
        feedbackRow.alignment = .top
        feedbackRow.spacing = 8.0
        self.preview.addArrangedSubview(feedbackRow)
        self.stack.addArrangedSubview(self.label("НАСТРОЙКИ", style: .caption1))
        self.controls.axis = .vertical
        self.controls.spacing = 16.0
        self.stack.addArrangedSubview(self.controls)
        self.configureControls()
        self.applicationStatus.numberOfLines = 0
        self.applicationStatus.font = UIFont.preferredFont(forTextStyle: .footnote)
        self.applicationStatus.adjustsFontForContentSizeCategory = true
        self.stack.addArrangedSubview(self.applicationStatus)
        self.setupButton(self.saveButton, title: "Сохранить настройки", symbol: "checkmark", action: { [weak self] in self?.save() })
        self.stack.addArrangedSubview(self.saveButton)
        let reset = self.button("Сбросить этот раздел", symbol: "arrow.counterclockwise", action: { [weak self] in self?.reset() })
        self.stack.addArrangedSubview(reset)
        self.setupButton(self.restartButton, title: "Перезапустить и применить", symbol: "arrow.clockwise", action: { vantagramRestartApp() })
        self.restartButton.isHidden = true
        self.stack.addArrangedSubview(self.restartButton)
        self.refresh()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        self.animation?.stopAnimation(true)
    }

    private func label(_ text: String, style: UIFont.TextStyle = .body) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = UIFont.preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textColor = self.presentationData.theme.list.itemPrimaryTextColor
        self.themedLabels.add(label)
        return label
    }

    private func setupButton(_ button: UIButton, title: String, symbol: String, action: @escaping () -> Void) {
        var configuration = UIButton.Configuration.plain()
        configuration.title = title
        configuration.image = UIImage(systemName: symbol)
        configuration.imagePadding = 10.0
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 12.0, leading: 12.0, bottom: 12.0, trailing: 12.0)
        button.configuration = configuration
        button.titleLabel?.numberOfLines = 0
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.contentHorizontalAlignment = .leading
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44.0).isActive = true
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
    }

    private func button(_ title: String, symbol: String, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        self.setupButton(button, title: title, symbol: symbol, action: action)
        return button
    }

    private func addBubble(_ bubble: VantagramPreviewBubble, incoming: Bool) {
        let row = UIStackView()
        row.alignment = .top
        let space = UIView()
        space.widthAnchor.constraint(equalToConstant: 24.0).isActive = true
        row.addArrangedSubview(incoming ? bubble : space)
        row.addArrangedSubview(incoming ? space : bubble)
        self.preview.addArrangedSubview(row)
    }

    private func slider(_ title: String, value: Double, range: ClosedRange<Double>, step: Double, suffix: String = "", update: @escaping (Double) -> Void) {
        let caption = self.label("\(title): \(Int(value.rounded()))\(suffix)")
        let slider = UISlider()
        slider.minimumValue = Float(range.lowerBound)
        slider.maximumValue = Float(range.upperBound)
        slider.value = Float(value)
        slider.accessibilityLabel = title
        slider.heightAnchor.constraint(greaterThanOrEqualToConstant: 44.0).isActive = true
        slider.addAction(UIAction { [weak self, weak slider, weak caption] _ in
            guard let self, let slider else { return }
            let value = min(range.upperBound, max(range.lowerBound, (Double(slider.value) / step).rounded() * step))
            slider.value = Float(value)
            caption?.text = "\(title): \(Int(value.rounded()))\(suffix)"
            slider.accessibilityValue = "\(Int(value.rounded()))\(suffix)"
            update(value)
            self.didChange()
        }, for: .valueChanged)
        self.controls.addArrangedSubview(caption)
        self.controls.addArrangedSubview(slider)
    }

    private func toggle(_ title: String, value: Bool, update: @escaping (Bool) -> Void) {
        let control = UISwitch()
        control.isOn = value
        control.accessibilityLabel = title
        control.addAction(UIAction { [weak self, weak control] _ in
            guard let control else { return }
            update(control.isOn)
            self?.didChange()
        }, for: .valueChanged)
        let row = UIStackView(arrangedSubviews: [self.label(title), control])
        row.alignment = .center
        row.spacing = 12.0
        self.controls.addArrangedSubview(row)
    }

    private func configureControls() {
        for view in self.controls.arrangedSubviews {
            self.controls.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        self.fontButtons.removeAll()
        self.actionButtons.removeAll()
        self.iconButtons.removeAll()
        for recognizer in self.incoming.gestureRecognizers ?? [] { self.incoming.removeGestureRecognizer(recognizer) }
        for recognizer in self.outgoing.gestureRecognizers ?? [] { self.outgoing.removeGestureRecognizer(recognizer) }
        switch self.kind {
        case .bubbles:
            self.toggle("Радиус из темы", value: self.draft.bubbleRadius < 0.0, update: { [weak self] value in
                guard let self else { return }
                self.draft.bubbleRadius = value ? -1.0 : min(22.0, max(0.0, Double(self.themeCorners.mainRadius)))
                self.configureControls()
            })
            if self.draft.bubbleRadius >= 0.0 {
                self.slider("Радиус углов", value: self.draft.bubbleRadius, range: 0.0 ... 22.0, step: 1.0, update: { [weak self] in self?.draft.bubbleRadius = $0 })
            }
            self.toggle("Хвостики у сообщений", value: !self.draft.bubbleNoTails, update: { [weak self] in self?.draft.bubbleNoTails = !$0 })
        case .fonts:
            let target = UISegmentedControl(items: ["Интерфейс", "Сообщения"])
            target.selectedSegmentIndex = self.fontTarget
            target.accessibilityLabel = "Где изменить шрифт"
            target.heightAnchor.constraint(greaterThanOrEqualToConstant: 44.0).isActive = true
            target.addAction(UIAction { [weak self, weak target] _ in
                guard let self, let target else { return }
                self.fontTarget = target.selectedSegmentIndex
                self.configureControls()
                self.refresh()
            }, for: .valueChanged)
            self.controls.addArrangedSubview(target)
            var fonts = [("default", "Системный"), ("rounded", "Скруглённый"), ("serif", "С засечками"), ("monospaced", "Моноширинный")]
            if self.fontTarget == 1 { fonts.insert(("inherit", "Как у интерфейса"), at: 0) }
            for (id, title) in fonts {
                let button = self.button(title, symbol: "circle", action: { [weak self] in
                    guard let self else { return }
                    if self.fontTarget == 0 { self.draft.interfaceFont = id } else { self.draft.messageFont = id }
                    self.didChange()
                })
                let design = id == "inherit" ? self.draft.interfaceFont : id
                let font = UIFontMetrics(forTextStyle: .body).scaledFont(for: VantagramUI.applyFontDesign(UIFont.systemFont(ofSize: 17.0), design: design))
                button.configuration?.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
                    var attributes = attributes
                    attributes.font = font
                    return attributes
                }
                self.fontButtons.append((button, id))
                self.controls.addArrangedSubview(button)
            }
        case .chatList:
            self.slider("Размер аватарок", value: self.draft.listAvatarScale * 100.0, range: 50.0 ... 100.0, step: 5.0, suffix: "%", update: { [weak self] in self?.draft.listAvatarScale = $0 / 100.0 })
            self.slider("Отступы строк", value: self.draft.listRowPadding, range: 2.0 ... 14.0, step: 1.0, update: { [weak self] in self?.draft.listRowPadding = $0 })
            self.slider("Закругление аватарок", value: self.draft.avatarRadius * 200.0, range: 0.0 ... 100.0, step: 1.0, suffix: "%", update: { [weak self] in self?.draft.avatarRadius = $0 / 200.0 })
        case .gestures:
            self.incoming.textLabel.text = "Дважды нажми на это сообщение"
            self.incoming.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(self.testDoubleTap)))
            if let tap = self.incoming.gestureRecognizers?.last as? UITapGestureRecognizer { tap.numberOfTapsRequired = 2 }
            self.controls.addArrangedSubview(self.label("ДВОЙНОЙ ТАП", style: .caption1))
            for (id, title, symbol) in [("reaction", "Реакция", "hand.thumbsup"), ("reply", "Ответить", "arrowshape.turn.up.left"), ("copy", "Копировать", "doc.on.doc"), ("none", "Ничего", "minus.circle")] {
                let button = self.button(title, symbol: symbol, action: { [weak self] in
                    self?.doubleTapAction = id
                    self?.didChange()
                    self?.testDoubleTap()
                })
                self.actionButtons.append((button, id))
                self.controls.addArrangedSubview(button)
            }
            self.controls.addArrangedSubview(self.label("ДЕЙСТВИЯ ПРИ СВАЙПЕ ВЛЕВО", style: .caption1))
            for (key, title) in [("hideMute", "Звук"), ("hidePin", "Закрепить"), ("hideArchive", "Архив"), ("hideDelete", "Удалить")] {
                self.toggle(title, value: !self.hiddenActions.contains(key), update: { [weak self] value in
                    self?.hiddenActions.removeAll { $0 == key }
                    if !value { self?.hiddenActions.append(key) }
                })
            }
            self.swipeActions.axis = .vertical
            self.swipeActions.spacing = 4.0
            self.swipeActions.isHidden = true
            if self.swipeActions.superview == nil { self.preview.addArrangedSubview(self.swipeActions) }
            self.outgoing.textLabel.text = "Свайпни влево, чтобы увидеть действия"
            let swipe = UISwipeGestureRecognizer(target: self, action: #selector(self.testSwipe))
            swipe.direction = .left
            self.outgoing.addGestureRecognizer(swipe)
            self.controls.addArrangedSubview(self.button("Попробовать двойной тап", symbol: "hand.tap", action: { [weak self] in self?.testDoubleTap() }))
            self.controls.addArrangedSubview(self.button("Показать действия свайпа", symbol: "hand.draw", action: { [weak self] in self?.testSwipe() }))
        case .deleted:
            self.incoming.textLabel.text = "Обычное сообщение"
            self.outgoing.textLabel.text = "Так выглядит сохранённое удалённое сообщение"
            self.slider("Видимость сообщения", value: self.deletedAlpha * 100.0, range: 25.0 ... 100.0, step: 5.0, suffix: "%", update: { [weak self] in self?.deletedAlpha = $0 / 100.0 })
            for (symbol, title) in [("trash.fill", "Корзина"), ("xmark.bin.fill", "Корзина с крестиком"), ("xmark.circle.fill", "Крестик"), ("eye.slash.fill", "Перечёркнутый глаз"), ("minus.circle.fill", "Минус"), ("exclamationmark.circle.fill", "Восклицательный знак"), ("flame.fill", "Огонь"), ("bolt.fill", "Молния")] {
                let button = self.button(title, symbol: symbol, action: { [weak self] in
                    self?.deletedIcon = symbol
                    self?.didChange()
                })
                self.iconButtons.append((button, symbol))
                self.controls.addArrangedSubview(button)
            }
        case .animation:
            self.controls.addArrangedSubview(self.label("Выбери скорость и повтори переход. Пример не запускается автоматически.", style: .footnote))
            for (factor, title) in [(0.35, "Очень быстро"), (0.6, "Быстро"), (1.0, "Обычно"), (1.6, "Медленно"), (2.5, "Очень медленно")] {
                let button = self.button(title, symbol: "circle", action: { [weak self] in
                    self?.animationFactor = factor
                    self?.didChange()
                    self?.playAnimation()
                })
                self.actionButtons.append((button, "\(factor)"))
                self.controls.addArrangedSubview(button)
            }
            self.controls.addArrangedSubview(self.button("Повторить анимацию", symbol: "play", action: { [weak self] in self?.playAnimation() }))
        }
    }

    private func didChange() {
        self.changed = true
        self.restartButton.isHidden = true
        self.refresh()
    }

    func updatePresentationData(_ data: PresentationData, corners: PresentationChatBubbleCorners) {
        self.presentationData = data
        self.themeCorners = corners
        self.configureControls()
        self.refresh()
    }

    private func refresh() {
        let theme = self.presentationData.theme
        for label in self.themedLabels.allObjects { label.textColor = theme.list.itemPrimaryTextColor }
        self.backgroundColor = theme.list.blocksBackgroundColor
        self.tintColor = theme.list.itemAccentColor
        self.preview.backgroundColor = theme.list.itemBlocksBackgroundColor
        self.feedback.textColor = theme.list.itemSecondaryTextColor
        self.feedbackSymbol.tintColor = theme.list.itemAccentColor
        self.applicationStatus.textColor = theme.list.freeTextColor
        self.incoming.update(presentationData: self.presentationData, themeCorners: self.themeCorners, draft: self.draft)
        self.outgoing.update(presentationData: self.presentationData, themeCorners: self.themeCorners, draft: self.draft, deletedIcon: self.kind == .deleted ? self.deletedIcon : nil, showSeconds: VantagramGhost.showSeconds)
        self.outgoing.alpha = self.kind == .deleted ? CGFloat(self.deletedAlpha) : 1.0
        for row in self.chatRows {
            row.update(theme: theme, baseFontSize: self.presentationData.listsFontSize.baseDisplaySize, draft: self.draft)
            row.isHidden = self.kind == .fonts && self.fontTarget == 1
        }
        self.incoming.superview?.isHidden = self.kind == .fonts && self.fontTarget == 0
        self.outgoing.superview?.isHidden = self.kind == .fonts && self.fontTarget == 0
        for (button, id) in self.fontButtons {
            self.select(button, selected: id == (self.fontTarget == 0 ? self.draft.interfaceFont : self.draft.messageFont), replacesImage: true)
        }
        for (button, id) in self.actionButtons {
            self.select(button, selected: id == (self.kind == .animation ? "\(self.animationFactor)" : self.doubleTapAction), replacesImage: self.kind == .animation)
        }
        for (button, id) in self.iconButtons { self.select(button, selected: id == self.deletedIcon, replacesImage: false) }
        self.saveButton.isEnabled = self.changed
        self.applicationStatus.text = self.changed ? "Это предпросмотр. Нажми «Сохранить настройки», чтобы применить изменения. Возврат назад оставит прежние настройки." : "Попробуй изменить параметры. Настройки сохраняются только по кнопке."
        if self.kind.requiresRestart {
            self.applicationStatus.text?.append(" Оформление в приложении обновится после перезапуска.")
        }
        if self.kind == .chatList { self.feedback.text = "Пример списка: размер, форма аватарок и отступы меняются сразу." }
        if self.kind == .fonts { self.feedback.text = self.fontTarget == 0 ? "Пример шрифта интерфейса. Сообщения с настройкой «Как у интерфейса» тоже наследуют его." : "Пример шрифта сообщений. Список чатов использует шрифт интерфейса." }
        if self.kind == .bubbles { self.feedback.text = "Форма рисуется тем же генератором пузырей, что и в чатах. Фон и цвета здесь показаны без обоев." }
        if self.kind == .deleted { self.feedback.text = "Это локальный пример. Настройка меняет вид сообщений, сохранённых функцией архива." }
        if self.kind == .gestures { self.renderSwipeActions() }
    }

    private func select(_ button: UIButton, selected: Bool, replacesImage: Bool) {
        button.isSelected = selected
        button.configuration?.subtitle = selected ? "Выбрано" : nil
        if replacesImage { button.configuration?.image = UIImage(systemName: selected ? "checkmark.circle.fill" : "circle") }
        button.configuration?.background.backgroundColor = selected ? self.presentationData.theme.list.itemAccentColor.withAlphaComponent(0.12) : .clear
        button.accessibilityTraits = selected ? [.button, .selected] : [.button]
    }

    @objc private func testDoubleTap() {
        let result: String
        let symbol: String
        switch self.doubleTapAction {
        case "reply":
            result = "Ответ: сообщение выбрано для ответа"
            symbol = "arrowshape.turn.up.left.fill"
        case "copy":
            result = "Копирование: текст был бы скопирован"
            symbol = "doc.on.doc.fill"
        case "none":
            result = "Двойной тап отключён"
            symbol = "minus.circle"
        default:
            result = "Реакция: отметка «Нравится»"
            symbol = "hand.thumbsup.fill"
        }
        self.feedbackSymbol.image = UIImage(systemName: symbol)
        self.feedbackSymbol.isHidden = false
        self.feedback.text = result
        UIAccessibility.post(notification: .announcement, argument: result)
    }

    private func renderSwipeActions() {
        for view in self.swipeActions.arrangedSubviews {
            self.swipeActions.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        for (key, title, symbol) in [("hideMute", "Звук", "bell.slash"), ("hidePin", "Закрепить", "pin"), ("hideArchive", "Архив", "archivebox"), ("hideDelete", "Удалить", "trash")] where !self.hiddenActions.contains(key) {
            self.swipeActions.addArrangedSubview(self.button(title, symbol: symbol, action: { [weak self] in
                self?.feedback.text = "Действие «\(title)» доступно. Это демонстрационный чат."
            }))
        }
    }

    @objc private func testSwipe() {
        self.feedbackSymbol.isHidden = true
        self.swipeActions.isHidden.toggle()
        self.feedback.text = self.hiddenActions.count == 4 ? "Все действия свайпа скрыты" : "Показаны только включённые действия. Реальные чаты не изменяются."
    }

    private func playAnimation() {
        self.animation?.stopAnimation(true)
        self.outgoing.transform = .identity
        if UIAccessibility.isReduceMotionEnabled || self.presentationData.reduceMotion {
            self.feedback.text = "В системе включено уменьшение движения. Переход показан без перемещения."
            return
        }
        self.outgoing.transform = CGAffineTransform(translationX: 0.0, y: 24.0)
        let animator = UIViewPropertyAnimator(duration: 0.3 * self.animationFactor, curve: .easeOut) { [weak self] in
            self?.outgoing.transform = .identity
        }
        self.animation = animator
        animator.startAnimation()
        self.feedback.text = "Длительность примера: \(Int((300.0 * self.animationFactor).rounded())) мс"
    }

    private func save() {
        switch self.kind {
        case .bubbles, .fonts, .chatList:
            self.draft.save(defaults: .standard)
        case .gestures:
            VantagramUI.setDoubleTapAction(self.doubleTapAction)
            for key in ["hideMute", "hidePin", "hideArchive", "hideDelete"] { VantagramUI.setGestureFlag(key, self.hiddenActions.contains(key)) }
        case .deleted:
            VantagramGhost.setDeletedIcon(self.deletedIcon)
            VantagramGhost.setDeletedAlpha(self.deletedAlpha)
        case .animation:
            VantagramAnimation.setFactor(self.animationFactor)
        }
        self.changed = false
        self.refresh()
        self.applicationStatus.text = self.kind.requiresRestart ? "Сохранено. Можно продолжить настройку и перезапустить Vantagram позже." : "Сохранено. Настройки применены."
        if self.kind == .gestures { self.applicationStatus.text?.append(" Двойной тап уже применён; для действий свайпа нужен перезапуск.") }
        self.restartButton.isHidden = !self.kind.requiresRestart
        self.didSave()
        UIAccessibility.post(notification: .announcement, argument: "Настройки сохранены")
    }

    private func reset() {
        let defaults = VantagramDesignDraft()
        switch self.kind {
        case .bubbles:
            self.draft.bubbleRadius = defaults.bubbleRadius
            self.draft.bubbleNoTails = defaults.bubbleNoTails
        case .fonts:
            self.draft.interfaceFont = defaults.interfaceFont
            self.draft.messageFont = defaults.messageFont
        case .chatList:
            self.draft.avatarRadius = defaults.avatarRadius
            self.draft.listAvatarScale = defaults.listAvatarScale
            self.draft.listRowPadding = defaults.listRowPadding
        case .gestures:
            self.doubleTapAction = "reaction"
            self.hiddenActions.removeAll()
        case .deleted:
            self.deletedIcon = "trash.fill"
            self.deletedAlpha = 0.6
        case .animation:
            self.animationFactor = 1.0
        }
        self.configureControls()
        self.didChange()
    }
}

final class VantagramPreviewController: ViewController {
    private var presentationData: PresentationData
    private let kind: VantagramPreviewKind
    private let didSave: () -> Void
    private var contentView: VantagramPreviewView?
    private var themeCorners = PresentationChatBubbleCorners(mainRadius: 16.0, auxiliaryRadius: 8.0, mergeBubbleCorners: true)
    private let presentationDisposable = MetaDisposable()

    init(context: AccountContext, kind: VantagramPreviewKind, didSave: @escaping () -> Void = {}) {
        self.presentationData = context.sharedContext.currentPresentationData.with { $0 }
        self.kind = kind
        self.didSave = didSave
        super.init(navigationBarPresentationData: NavigationBarPresentationData(presentationTheme: self.presentationData.theme, presentationStrings: self.presentationData.strings, style: .glass))
        self._hasGlassStyle = true
        self.navigationItem.title = kind.title
        self.statusBar.statusBarStyle = self.presentationData.theme.rootController.statusBarStyle.style
        self.supportedOrientations = ViewControllerSupportedOrientations(regularSize: .all, compactSize: .all)
        self.presentationDisposable.set((combineLatest(
            context.sharedContext.presentationData,
            context.sharedContext.accountManager.sharedData(keys: Set([ApplicationSpecificSharedDataKeys.presentationThemeSettings]))
        ) |> deliverOnMainQueue).start(next: { [weak self] data, view in
            guard let self else { return }
            self.presentationData = data
            let settings = view.entries[ApplicationSpecificSharedDataKeys.presentationThemeSettings]?.get(PresentationThemeSettings.self) ?? PresentationThemeSettings.defaultSettings
            self.themeCorners = PresentationChatBubbleCorners(mainRadius: CGFloat(settings.chatBubbleSettings.mainRadius), auxiliaryRadius: CGFloat(settings.chatBubbleSettings.auxiliaryRadius), mergeBubbleCorners: settings.chatBubbleSettings.mergeBubbleCorners)
            self.navigationBar?.updatePresentationData(NavigationBarPresentationData(presentationTheme: data.theme, presentationStrings: data.strings, style: .glass), transition: .immediate)
            self.statusBar.statusBarStyle = data.theme.rootController.statusBarStyle.style
            self.contentView?.updatePresentationData(data, corners: self.themeCorners)
        }))
    }

    required init(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        self.presentationDisposable.dispose()
    }

    override func loadDisplayNode() {
        super.loadDisplayNode()
        self.displayNode = ASDisplayNode()
        let content = VantagramPreviewView(presentationData: self.presentationData, kind: self.kind, didSave: self.didSave)
        self.displayNode.view.addSubview(content)
        self.contentView = content
        content.updatePresentationData(self.presentationData, corners: self.themeCorners)
        self.displayNodeDidLoad()
    }

    override func containerLayoutUpdated(_ layout: ContainerViewLayout, transition: ContainedViewLayoutTransition) {
        super.containerLayoutUpdated(layout, transition: transition)
        let top = self.navigationLayout(layout: layout).navigationFrame.maxY
        var insets = layout.insets(options: [])
        insets.left = max(insets.left, layout.safeInsets.left)
        insets.right = max(insets.right, layout.safeInsets.right)
        insets.bottom = max(insets.bottom, layout.safeInsets.bottom)
        self.contentView?.frame = CGRect(x: insets.left, y: top, width: max(0.0, layout.size.width - insets.left - insets.right), height: max(0.0, layout.size.height - top - insets.bottom))
    }
}
