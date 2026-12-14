// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

/// Words of the brightness and sound bands on the trackpad's edges. Same
/// contract as the other fork strings: memberwise init in declaration
/// order, one static per language.
struct ForkTrackpadEdgeSliderStrings {
    let title: String
    let caption: String
    let left: String
    let right: String
    let brightness: String
    let volume: String
    let nothing: String
    let bandTitle: String
    let bandNarrow: String
    let bandMedium: String
    let bandWide: String
    let speedTitle: String
    let speedSlow: String
    let speedNormal: String
    let speedFast: String

    static func strings(_ language: AppLanguage) -> ForkTrackpadEdgeSliderStrings {
        switch language {
        case .enUS: return .enUS
        case .ptBR: return .ptBR
        case .tr: return .tr
        case .ru: return .ru
        case .es: return .es
        case .sk: return .sk
        case .de: return .de
        case .fr: return .fr
        case .it: return .it
        case .ja: return .ja
        case .ko: return .ko
        case .zhHans: return .zhHans
        case .zhTW: return .zhTW
        case .zhHK: return .zhHK
        case .uk: return .uk
        }
    }

    func action(_ action: ForkTrackpadEdgeAction) -> String {
        switch action {
        case .brightness: return brightness
        case .volume: return volume
        case .none: return nothing
        }
    }

    func band(_ band: ForkTrackpadEdgeBand) -> String {
        switch band {
        case .narrow: return bandNarrow
        case .medium: return bandMedium
        case .wide: return bandWide
        }
    }

    func speed(_ speed: ForkTrackpadEdgeSpeed) -> String {
        switch speed {
        case .slow: return speedSlow
        case .normal: return speedNormal
        case .fast: return speedFast
        }
    }
}

extension ForkTrackpadEdgeSliderStrings {
    static let enUS = ForkTrackpadEdgeSliderStrings(
        title: "Brightness and sound on the trackpad’s edges",
        caption: "Put two fingers on the left or right edge of the trackpad and slide them up or down to change the brightness or the sound. Everywhere else, scrolling works as usual.",
        left: "Left edge",
        right: "Right edge",
        brightness: "Brightness",
        volume: "Sound",
        nothing: "Nothing",
        bandTitle: "Edge width",
        bandNarrow: "Narrow",
        bandMedium: "Medium",
        bandWide: "Wide",
        speedTitle: "Speed",
        speedSlow: "Slow",
        speedNormal: "Normal",
        speedFast: "Fast"
    )

    static let ptBR = ForkTrackpadEdgeSliderStrings(
        title: "Brilho e som nas bordas do trackpad",
        caption: "Coloque dois dedos na borda esquerda ou direita do trackpad e deslize para cima ou para baixo para mudar o brilho ou o som. No resto do trackpad, a rolagem funciona normalmente.",
        left: "Borda esquerda",
        right: "Borda direita",
        brightness: "Brilho",
        volume: "Som",
        nothing: "Nada",
        bandTitle: "Largura da borda",
        bandNarrow: "Estreita",
        bandMedium: "Média",
        bandWide: "Larga",
        speedTitle: "Velocidade",
        speedSlow: "Lenta",
        speedNormal: "Normal",
        speedFast: "Rápida"
    )

    static let tr = ForkTrackpadEdgeSliderStrings(
        title: "Trackpad kenarlarında parlaklık ve ses",
        caption: "İki parmağınızı trackpad’in sol veya sağ kenarına koyup yukarı ya da aşağı kaydırarak parlaklığı veya sesi değiştirin. Diğer her yerde kaydırma her zamanki gibi çalışır.",
        left: "Sol kenar",
        right: "Sağ kenar",
        brightness: "Parlaklık",
        volume: "Ses",
        nothing: "Hiçbiri",
        bandTitle: "Kenar genişliği",
        bandNarrow: "Dar",
        bandMedium: "Orta",
        bandWide: "Geniş",
        speedTitle: "Hız",
        speedSlow: "Yavaş",
        speedNormal: "Normal",
        speedFast: "Hızlı"
    )

    static let ru = ForkTrackpadEdgeSliderStrings(
        title: "Яркость и звук по краям трекпада",
        caption: "Положите два пальца на левый или правый край трекпада и проведите вверх или вниз, чтобы изменить яркость или громкость. В остальной части трекпада прокрутка работает как обычно.",
        left: "Левый край",
        right: "Правый край",
        brightness: "Яркость",
        volume: "Звук",
        nothing: "Ничего",
        bandTitle: "Ширина края",
        bandNarrow: "Узкая",
        bandMedium: "Средняя",
        bandWide: "Широкая",
        speedTitle: "Скорость",
        speedSlow: "Медленно",
        speedNormal: "Обычно",
        speedFast: "Быстро"
    )

    static let es = ForkTrackpadEdgeSliderStrings(
        title: "Brillo y sonido en los bordes del trackpad",
        caption: "Pon dos dedos en el borde izquierdo o derecho del trackpad y deslízalos hacia arriba o hacia abajo para cambiar el brillo o el sonido. En el resto del trackpad, el desplazamiento funciona como siempre.",
        left: "Borde izquierdo",
        right: "Borde derecho",
        brightness: "Brillo",
        volume: "Sonido",
        nothing: "Nada",
        bandTitle: "Ancho del borde",
        bandNarrow: "Estrecho",
        bandMedium: "Medio",
        bandWide: "Ancho",
        speedTitle: "Velocidad",
        speedSlow: "Lenta",
        speedNormal: "Normal",
        speedFast: "Rápida"
    )

    static let sk = ForkTrackpadEdgeSliderStrings(
        title: "Jas a zvuk na okrajoch trackpadu",
        caption: "Položte dva prsty na ľavý alebo pravý okraj trackpadu a posúvajte ich hore alebo dole, aby ste zmenili jas alebo zvuk. Inde posúvanie funguje ako zvyčajne.",
        left: "Ľavý okraj",
        right: "Pravý okraj",
        brightness: "Jas",
        volume: "Zvuk",
        nothing: "Nič",
        bandTitle: "Šírka okraja",
        bandNarrow: "Úzka",
        bandMedium: "Stredná",
        bandWide: "Široká",
        speedTitle: "Rýchlosť",
        speedSlow: "Pomalá",
        speedNormal: "Normálna",
        speedFast: "Rýchla"
    )

    static let de = ForkTrackpadEdgeSliderStrings(
        title: "Helligkeit und Ton an den Trackpad-Rändern",
        caption: "Lege zwei Finger an den linken oder rechten Rand des Trackpads und schiebe sie nach oben oder unten, um Helligkeit oder Lautstärke zu ändern. Überall sonst scrollt es wie gewohnt.",
        left: "Linker Rand",
        right: "Rechter Rand",
        brightness: "Helligkeit",
        volume: "Ton",
        nothing: "Nichts",
        bandTitle: "Randbreite",
        bandNarrow: "Schmal",
        bandMedium: "Mittel",
        bandWide: "Breit",
        speedTitle: "Tempo",
        speedSlow: "Langsam",
        speedNormal: "Normal",
        speedFast: "Schnell"
    )

    static let fr = ForkTrackpadEdgeSliderStrings(
        title: "Luminosité et son au bord du trackpad",
        caption: "Pose deux doigts sur le bord gauche ou droit du trackpad et glisse-les vers le haut ou le bas pour régler la luminosité ou le son. Partout ailleurs, le défilement reste normal.",
        left: "Bord gauche",
        right: "Bord droit",
        brightness: "Luminosité",
        volume: "Son",
        nothing: "Rien",
        bandTitle: "Largeur du bord",
        bandNarrow: "Étroite",
        bandMedium: "Moyenne",
        bandWide: "Large",
        speedTitle: "Vitesse",
        speedSlow: "Lente",
        speedNormal: "Normale",
        speedFast: "Rapide"
    )

    static let it = ForkTrackpadEdgeSliderStrings(
        title: "Luminosità e suono ai bordi del trackpad",
        caption: "Appoggia due dita sul bordo sinistro o destro del trackpad e falle scorrere in alto o in basso per cambiare la luminosità o il suono. Altrove lo scorrimento funziona come sempre.",
        left: "Bordo sinistro",
        right: "Bordo destro",
        brightness: "Luminosità",
        volume: "Suono",
        nothing: "Niente",
        bandTitle: "Larghezza del bordo",
        bandNarrow: "Stretta",
        bandMedium: "Media",
        bandWide: "Larga",
        speedTitle: "Velocità",
        speedSlow: "Lenta",
        speedNormal: "Normale",
        speedFast: "Veloce"
    )

    static let ja = ForkTrackpadEdgeSliderStrings(
        title: "トラックパッドの端で明るさと音量",
        caption: "トラックパッドの左端または右端に2本指を置いて上下にスライドすると、明るさや音量を変えられます。それ以外の場所では通常どおりスクロールします。",
        left: "左端",
        right: "右端",
        brightness: "明るさ",
        volume: "音量",
        nothing: "なし",
        bandTitle: "端の幅",
        bandNarrow: "狭い",
        bandMedium: "標準",
        bandWide: "広い",
        speedTitle: "速さ",
        speedSlow: "遅い",
        speedNormal: "標準",
        speedFast: "速い"
    )

    static let ko = ForkTrackpadEdgeSliderStrings(
        title: "트랙패드 가장자리에서 밝기와 소리",
        caption: "트랙패드의 왼쪽 또는 오른쪽 가장자리에 두 손가락을 대고 위아래로 밀면 밝기나 소리가 바뀝니다. 다른 곳에서는 평소처럼 스크롤됩니다.",
        left: "왼쪽 가장자리",
        right: "오른쪽 가장자리",
        brightness: "밝기",
        volume: "소리",
        nothing: "없음",
        bandTitle: "가장자리 너비",
        bandNarrow: "좁게",
        bandMedium: "보통",
        bandWide: "넓게",
        speedTitle: "속도",
        speedSlow: "느리게",
        speedNormal: "보통",
        speedFast: "빠르게"
    )

    static let zhHans = ForkTrackpadEdgeSliderStrings(
        title: "在触控板边缘调节亮度和声音",
        caption: "将两根手指放在触控板的左边缘或右边缘，上下滑动即可调节亮度或声音。在其他位置，滚动照常进行。",
        left: "左边缘",
        right: "右边缘",
        brightness: "亮度",
        volume: "声音",
        nothing: "无",
        bandTitle: "边缘宽度",
        bandNarrow: "窄",
        bandMedium: "中",
        bandWide: "宽",
        speedTitle: "速度",
        speedSlow: "慢",
        speedNormal: "正常",
        speedFast: "快"
    )

    static let zhTW = ForkTrackpadEdgeSliderStrings(
        title: "在觸控式軌跡板邊緣調整亮度和聲音",
        caption: "將兩指放在觸控式軌跡板的左邊緣或右邊緣，上下滑動即可調整亮度或聲音。在其他位置，捲動照常運作。",
        left: "左邊緣",
        right: "右邊緣",
        brightness: "亮度",
        volume: "聲音",
        nothing: "無",
        bandTitle: "邊緣寬度",
        bandNarrow: "窄",
        bandMedium: "中",
        bandWide: "寬",
        speedTitle: "速度",
        speedSlow: "慢",
        speedNormal: "正常",
        speedFast: "快"
    )

    static let zhHK = ForkTrackpadEdgeSliderStrings(
        title: "在觸控板邊緣調校亮度和聲音",
        caption: "將兩隻手指放在觸控板的左邊緣或右邊緣，上下滑動即可調校亮度或聲音。在其他位置，捲動照常運作。",
        left: "左邊緣",
        right: "右邊緣",
        brightness: "亮度",
        volume: "聲音",
        nothing: "無",
        bandTitle: "邊緣闊度",
        bandNarrow: "窄",
        bandMedium: "中",
        bandWide: "闊",
        speedTitle: "速度",
        speedSlow: "慢",
        speedNormal: "正常",
        speedFast: "快"
    )

    static let uk = ForkTrackpadEdgeSliderStrings(
        title: "Яскравість і звук на краях трекпада",
        caption: "Покладіть два пальці на лівий або правий край трекпада й проведіть угору чи вниз, щоб змінити яскравість або звук. Деінде прокручування працює як завжди.",
        left: "Лівий край",
        right: "Правий край",
        brightness: "Яскравість",
        volume: "Звук",
        nothing: "Нічого",
        bandTitle: "Ширина краю",
        bandNarrow: "Вузька",
        bandMedium: "Середня",
        bandWide: "Широка",
        speedTitle: "Швидкість",
        speedSlow: "Повільно",
        speedNormal: "Звичайно",
        speedFast: "Швидко"
    )
}
