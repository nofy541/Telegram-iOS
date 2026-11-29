import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import PresentationDataUtils
import AccountContext

private let vantagramAvatarRadiusChoices: [(Double, String)] = [
    (0.5, "Круг"),
    (0.35, "Мягкий скруглённый квадрат"),
    (0.25, "Скруглённый квадрат"),
    (0.12, "Почти квадрат"),
    (0.0, "Квадрат")
]

private let vantagramBubbleRadiusChoices: [(Double, String)] = [
    (-1.0, "Как в теме"),
    (0.0, "Острые углы"),
    (6.0, "6"),
    (10.0, "10"),
    (14.0, "14"),
    (18.0, "18"),
    (22.0, "22")
]

private let vantagramInterfaceFontChoices: [(String, String)] = [
    ("default", "Системный"),
    ("rounded", "Скруглённый"),
    ("serif", "С засечками"),
    ("monospaced", "Моноширинный")
]

private func vantagramNearestTitle(_ choices: [(Double, String)], _ value: Double) -> String {
    var best = choices[0]
    for item in choices {
        if abs(item.0 - value) < abs(best.0 - value) {
            best = item
        }
    }
    return best.1
}

private func vantagramStringTitle(_ choices: [(String, String)], _ id: String) -> String {
    for item in choices {
        if item.0 == id {
            return item.1
        }
    }
    return choices[0].1
}

private final class VantagramDesignArguments {
    let tap: (String) -> Void
    let toggle: (String, Bool) -> Void

    init(tap: @escaping (String) -> Void, toggle: @escaping (String, Bool) -> Void) {
        self.tap = tap
        self.toggle = toggle
    }
}

private enum VantagramDesignEntry: ItemListNodeEntry {
    case header(Int32, Int32, String)
    case link(Int32, Int32, String, String, String)
    case toggle(Int32, Int32, String, String, Bool)
    case action(Int32, Int32, String, String)
    case footer(Int32, Int32, String)

    var section: ItemListSectionId {
        switch self {
        case let .header(_, section, _):
            return section
        case let .link(_, section, _, _, _):
            return section
        case let .toggle(_, section, _, _, _):
            return section
        case let .action(_, section, _, _):
            return section
        case let .footer(_, section, _):
            return section
        }
    }

    var stableId: Int32 {
        switch self {
        case let .header(index, _, _):
            return index
        case let .link(index, _, _, _, _):
            return index
        case let .toggle(index, _, _, _, _):
            return index
        case let .action(index, _, _, _):
            return index
        case let .footer(index, _, _):
            return index
        }
    }

    static func <(lhs: VantagramDesignEntry, rhs: VantagramDesignEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! VantagramDesignArguments
        switch self {
        case let .header(_, section, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: section)
        case let .link(_, section, key, title, label):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, title: title, label: label, sectionId: section, style: .blocks, action: {
                arguments.tap(key)
            })
        case let .toggle(_, section, key, title, value):
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: title, value: value, sectionId: section, style: .blocks, updated: { value in
                arguments.toggle(key, value)
            })
        case let .action(_, section, key, title):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: title, kind: .generic, alignment: .natural, sectionId: section, style: .blocks, action: {
                arguments.tap(key)
            })
        case let .footer(_, section, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: section)
        }
    }
}

private func vantagramDesignEntries() -> [VantagramDesignEntry] {
    var entries: [VantagramDesignEntry] = []
    var index: Int32 = 0
    func next() -> Int32 {
        index += 1
        return index
    }

    entries.append(.header(next(), 0, "АВАТАРКИ"))
    entries.append(.link(next(), 0, "avatarRadius", "Закругление аватарок", vantagramNearestTitle(vantagramAvatarRadiusChoices, VantagramUI.storedAvatarRadius)))
    entries.append(.footer(next(), 0, "Форма аватарок в списке чатов, в чатах и в профилях."))

    entries.append(.header(next(), 1, "ПУЗЫРИ СООБЩЕНИЙ"))
    entries.append(.link(next(), 1, "bubbleRadius", "Форма сообщений", vantagramNearestTitle(vantagramBubbleRadiusChoices, VantagramUI.storedBubbleRadius)))
    entries.append(.footer(next(), 1, "Живой пример переписки: радиус углов и хвостики. Изменения можно попробовать перед сохранением."))

    entries.append(.header(next(), 2, "ШРИФТЫ И РАЗМЕРЫ"))
    entries.append(.link(next(), 2, "interfaceFont", "Шрифты интерфейса и сообщений", vantagramStringTitle(vantagramInterfaceFontChoices, VantagramUI.storedFontDesign)))
    entries.append(.link(next(), 2, "textSize", "Размер текста", ""))
    entries.append(.footer(next(), 2, "Размер текста открывает стандартный экран с ползунком и живым примером чата."))

    entries.append(.header(next(), 3, "СПИСОК ЧАТОВ"))
    entries.append(.link(next(), 3, "listAvatar", "Размер, форма и плотность", "Предпросмотр"))
    entries.append(.footer(next(), 3, "Три ползунка и пример списка чатов. Результат виден сразу."))

    entries.append(.header(next(), 6, "ЖЕСТЫ"))
    entries.append(.link(next(), 6, "doubleTap", "Двойной тап и действия свайпа", "Попробовать"))
    entries.append(.footer(next(), 6, "Проверь выбранное действие на демонстрационном сообщении. Реальные чаты не изменяются."))

    entries.append(.header(next(), 8, "МЕДИА В ЧАТАХ"))
    entries.append(.toggle(next(), 8, "mediaMonths", "Подписи месяцев в медиа", VantagramUI.mediaMonthLabels))
    entries.append(.footer(next(), 8, "В общих медиа чата на первом фото каждого месяца появляется подпись с названием месяца. Применяется при следующем открытии медиа."))

    entries.append(.header(next(), 4, "ПРИМЕНЕНИЕ"))
    entries.append(.action(next(), 4, "restart", "Перезапустить и применить"))
    entries.append(.footer(next(), 4, "Изменения вступают в силу после перезапуска. Приложение закроется, а через секунду придёт уведомление: нажми на него, чтобы открыть Vantagram."))

    entries.append(.header(next(), 5, "СТАНДАРТНЫЕ ЭКРАНЫ TELEGRAM"))
    entries.append(.link(next(), 5, "themes", "Оформление и темы", ""))
    entries.append(.link(next(), 5, "telegramBubbles", "Форма пузырей Telegram", ""))
    return entries
}

func vantagramDesignController(context: AccountContext) -> ViewController {
    let refresh = ValuePromise<Int>(0, ignoreRepeated: false)
    var counter = 0
    var pushControllerImpl: ((ViewController) -> Void)?

    func changed() {
        counter += 1
        refresh.set(counter)
    }

    let arguments = VantagramDesignArguments(
        tap: { key in
            switch key {
            case "avatarRadius":
                pushControllerImpl?(VantagramPreviewController(context: context, kind: .chatList, didSave: changed))
            case "bubbleRadius":
                pushControllerImpl?(VantagramPreviewController(context: context, kind: .bubbles, didSave: changed))
            case "interfaceFont", "messageFont":
                pushControllerImpl?(VantagramPreviewController(context: context, kind: .fonts, didSave: changed))
            case "listAvatar", "listRow":
                pushControllerImpl?(VantagramPreviewController(context: context, kind: .chatList, didSave: changed))
            case "doubleTap":
                pushControllerImpl?(VantagramPreviewController(context: context, kind: .gestures, didSave: changed))
            case "textSize":
                let _ = (context.sharedContext.accountManager.sharedData(keys: Set([ApplicationSpecificSharedDataKeys.presentationThemeSettings]))
                |> take(1)
                |> deliverOnMainQueue).start(next: { view in
                    let settings = view.entries[ApplicationSpecificSharedDataKeys.presentationThemeSettings]?.get(PresentationThemeSettings.self) ?? PresentationThemeSettings.defaultSettings
                    pushControllerImpl?(TextSizeSelectionController(context: context, presentationThemeSettings: settings))
                })
            case "telegramBubbles":
                let _ = (context.sharedContext.accountManager.sharedData(keys: Set([ApplicationSpecificSharedDataKeys.presentationThemeSettings]))
                |> take(1)
                |> deliverOnMainQueue).start(next: { view in
                    let settings = view.entries[ApplicationSpecificSharedDataKeys.presentationThemeSettings]?.get(PresentationThemeSettings.self) ?? PresentationThemeSettings.defaultSettings
                    pushControllerImpl?(BubbleSettingsController(context: context, presentationThemeSettings: settings))
                })
            case "themes":
                pushControllerImpl?(themeSettingsController(context: context))
            case "restart":
                vantagramRestartApp()
            default:
                break
            }
        },
        toggle: { key, value in
            if key == "mediaMonths" {
                VantagramUI.setMediaMonthLabels(value)
                changed()
            }
        }
    )

    let signal = combineLatest(queue: .mainQueue(),
        context.sharedContext.presentationData,
        refresh.get()
    )
    |> deliverOnMainQueue
    |> map { presentationData, _ -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text("Дизайн Vantagram"), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: vantagramDesignEntries(), style: .blocks, animateChanges: true)
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    controller.didAppear = { _ in
        changed()
    }
    pushControllerImpl = { [weak controller] c in
        controller?.push(c)
    }
    return controller
}
