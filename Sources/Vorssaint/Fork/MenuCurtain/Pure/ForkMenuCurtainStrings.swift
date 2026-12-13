// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

/// Curtain's words: its icon, its menu, its notes and its settings page.
/// Same contract as the other fork strings: memberwise init in declaration
/// order, one static per language. `rehideSeconds` takes the seconds (`%d`).
struct ForkMenuCurtainStrings {
    let title: String
    let summary: String
    let tooltip: String
    let firstHint: String
    let needsAccessibility: String
    let menuShow: String
    let menuHide: String
    let menuSettings: String
    let unavailable: String
    let howToTitle: String
    let howToBody: String
    let iconTitle: String
    let iconChevron: String
    let iconDot: String
    let iconEllipsis: String
    let iconEye: String
    let iconDoubleChevron: String
    let behaviorTitle: String
    let rehideTitle: String
    let rehideNever: String
    let rehideSeconds: String
    let rehideMinute: String
    let hideAtLaunch: String
    let emptyClick: String
    let emptyClickDetail: String
    let limits: String

    static func strings(_ language: AppLanguage) -> ForkMenuCurtainStrings {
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
        case .uk: return .uk
        case .zhHans: return .zhHans
        case .zhTW: return .zhTW
        case .zhHK: return .zhHK
        }
    }

    func rehide(_ seconds: Int) -> String {
        switch seconds {
        case ..<1: return rehideNever
        case 60: return rehideMinute
        default: return String(format: rehideSeconds, seconds)
        }
    }
}

extension ForkMenuCurtainStrings {
    static let enUS = ForkMenuCurtainStrings(
        title: "Curtain",
        summary: "Hides the menu bar icons you choose: place them left of Curtain’s icon, then click it to hide or show them.",
        tooltip: "Curtain: show or hide icons",
        firstHint: "Hold ⌘ and drag the icons to hide to the left of this one. Then click it to hide or show them.",
        needsAccessibility: "Curtain needs Accessibility to see where your icons are. Turn it on in the Curtain settings.",
        menuShow: "Show Icons",
        menuHide: "Hide Icons",
        menuSettings: "Curtain Settings…",
        unavailable: "Curtain needs macOS 27 or later.",
        howToTitle: "How it works",
        howToBody: "Hold ⌘ and drag the icons to hide to the left of Curtain’s icon in the menu bar. A click on it hides or shows them; a right click opens its menu.",
        iconTitle: "Icon",
        iconChevron: "Chevron",
        iconDot: "Dot",
        iconEllipsis: "Three dots",
        iconEye: "Eye",
        iconDoubleChevron: "Double chevron",
        behaviorTitle: "Behavior",
        rehideTitle: "Hide again automatically",
        rehideNever: "Never",
        rehideSeconds: "After %d s",
        rehideMinute: "After 1 min",
        hideAtLaunch: "Hide icons when the app starts",
        emptyClick: "Click an empty spot of the menu bar to show or hide",
        emptyClickDetail: "A click between the app menus and the icons does the same as a click on Curtain’s icon.",
        limits: "Icons are hidden app by app: an app with several icons hides them all. The clock, Wi-Fi, battery and Control Center always stay visible, and everything shows while another app uses the microphone or camera.")

    static let ptBR = ForkMenuCurtainStrings(
        title: "Cortina",
        summary: "Oculta os ícones da barra de menus que você escolher: coloque-os à esquerda do ícone da Cortina e clique nele para ocultá-los ou mostrá-los.",
        tooltip: "Cortina: mostrar ou ocultar ícones",
        firstHint: "Segure ⌘ e arraste os ícones a ocultar para a esquerda deste. Depois clique nele para ocultá-los ou mostrá-los.",
        needsAccessibility: "A Cortina precisa de Acessibilidade para ver onde estão seus ícones. Ative-a nos ajustes da Cortina.",
        menuShow: "Mostrar ícones",
        menuHide: "Ocultar ícones",
        menuSettings: "Ajustes da Cortina…",
        unavailable: "A Cortina requer o macOS 27 ou posterior.",
        howToTitle: "Como funciona",
        howToBody: "Segure ⌘ e arraste os ícones a ocultar para a esquerda do ícone da Cortina na barra de menus. Um clique oculta ou mostra os ícones; um clique direito abre o menu dela.",
        iconTitle: "Ícone",
        iconChevron: "Divisa",
        iconDot: "Ponto",
        iconEllipsis: "Três pontos",
        iconEye: "Olho",
        iconDoubleChevron: "Divisa dupla",
        behaviorTitle: "Comportamento",
        rehideTitle: "Ocultar de novo automaticamente",
        rehideNever: "Nunca",
        rehideSeconds: "Após %d s",
        rehideMinute: "Após 1 min",
        hideAtLaunch: "Ocultar os ícones ao abrir o app",
        emptyClick: "Clicar num espaço vazio da barra de menus para mostrar ou ocultar",
        emptyClickDetail: "Um clique entre os menus do app e os ícones faz o mesmo que um clique no ícone da Cortina.",
        limits: "Os ícones são ocultados app por app: um app com vários ícones oculta todos. O relógio, o Wi-Fi, a bateria e a Central de Controle ficam sempre visíveis, e tudo aparece enquanto outro app usa o microfone ou a câmera.")

    static let tr = ForkMenuCurtainStrings(
        title: "Perde",
        summary: "Seçtiğin menü çubuğu simgelerini gizler: onları Perde simgesinin soluna yerleştir, sonra gizlemek veya göstermek için simgeye tıkla.",
        tooltip: "Perde: simgeleri göster veya gizle",
        firstHint: "⌘ tuşunu basılı tut ve gizlenecek simgeleri bunun soluna sürükle. Sonra gizlemek veya göstermek için buna tıkla.",
        needsAccessibility: "Perde, simgelerinin nerede olduğunu görmek için Erişilebilirlik iznine ihtiyaç duyar. Perde ayarlarından aç.",
        menuShow: "Simgeleri Göster",
        menuHide: "Simgeleri Gizle",
        menuSettings: "Perde Ayarları…",
        unavailable: "Perde, macOS 27 veya daha yenisini gerektirir.",
        howToTitle: "Nasıl çalışır",
        howToBody: "⌘ tuşunu basılı tut ve gizlenecek simgeleri menü çubuğunda Perde simgesinin soluna sürükle. Simgeye tıklamak onları gizler veya gösterir; sağ tıklamak menüsünü açar.",
        iconTitle: "Simge",
        iconChevron: "Ok",
        iconDot: "Nokta",
        iconEllipsis: "Üç nokta",
        iconEye: "Göz",
        iconDoubleChevron: "Çift ok",
        behaviorTitle: "Davranış",
        rehideTitle: "Otomatik olarak yeniden gizle",
        rehideNever: "Asla",
        rehideSeconds: "%d sn sonra",
        rehideMinute: "1 dk sonra",
        hideAtLaunch: "Uygulama açılınca simgeleri gizle",
        emptyClick: "Göstermek veya gizlemek için menü çubuğunun boş bir yerine tıkla",
        emptyClickDetail: "Uygulama menüleri ile simgeler arasına bir tıklama, Perde simgesine tıklamakla aynıdır.",
        limits: "Simgeler uygulama uygulama gizlenir: birden çok simgesi olan bir uygulama hepsini gizler. Saat, Wi-Fi, pil ve Denetim Merkezi her zaman görünür kalır; başka bir uygulama mikrofonu veya kamerayı kullanırken her şey görünür.")

    static let ru = ForkMenuCurtainStrings(
        title: "Шторка",
        summary: "Скрывает выбранные значки строки меню: поместите их левее значка Шторки и нажмите на него, чтобы скрыть или показать их.",
        tooltip: "Шторка: показать или скрыть значки",
        firstHint: "Удерживая ⌘, перетащите значки, которые нужно скрыть, левее этого. Затем нажмите на него, чтобы скрыть или показать их.",
        needsAccessibility: "Шторке нужен Универсальный доступ, чтобы видеть, где ваши значки. Включите его в настройках Шторки.",
        menuShow: "Показать значки",
        menuHide: "Скрыть значки",
        menuSettings: "Настройки Шторки…",
        unavailable: "Для Шторки нужна macOS 27 или новее.",
        howToTitle: "Как это работает",
        howToBody: "Удерживая ⌘, перетащите значки, которые нужно скрыть, левее значка Шторки в строке меню. Нажатие скрывает или показывает их, правый клик открывает её меню.",
        iconTitle: "Значок",
        iconChevron: "Шеврон",
        iconDot: "Точка",
        iconEllipsis: "Три точки",
        iconEye: "Глаз",
        iconDoubleChevron: "Двойной шеврон",
        behaviorTitle: "Поведение",
        rehideTitle: "Снова скрывать автоматически",
        rehideNever: "Никогда",
        rehideSeconds: "Через %d с",
        rehideMinute: "Через 1 мин",
        hideAtLaunch: "Скрывать значки при запуске приложения",
        emptyClick: "Нажатие на пустое место строки меню показывает или скрывает",
        emptyClickDetail: "Нажатие между меню приложения и значками работает как нажатие на значок Шторки.",
        limits: "Значки скрываются по приложениям: если у приложения несколько значков, скрываются все. Часы, Wi-Fi, аккумулятор и Пункт управления всегда видны, а пока другое приложение использует микрофон или камеру, видно всё.")

    static let es = ForkMenuCurtainStrings(
        title: "Cortina",
        summary: "Oculta los iconos de la barra de menús que elijas: colócalos a la izquierda del icono de Cortina y haz clic en él para ocultarlos o mostrarlos.",
        tooltip: "Cortina: mostrar u ocultar iconos",
        firstHint: "Mantén ⌘ pulsado y arrastra los iconos que quieras ocultar a la izquierda de este. Luego haz clic en él para ocultarlos o mostrarlos.",
        needsAccessibility: "Cortina necesita Accesibilidad para ver dónde están tus iconos. Actívala en los ajustes de Cortina.",
        menuShow: "Mostrar iconos",
        menuHide: "Ocultar iconos",
        menuSettings: "Ajustes de Cortina…",
        unavailable: "Cortina necesita macOS 27 o posterior.",
        howToTitle: "Cómo funciona",
        howToBody: "Mantén ⌘ pulsado y arrastra los iconos que quieras ocultar a la izquierda del icono de Cortina en la barra de menús. Un clic los oculta o los muestra; un clic derecho abre su menú.",
        iconTitle: "Icono",
        iconChevron: "Chevrón",
        iconDot: "Punto",
        iconEllipsis: "Tres puntos",
        iconEye: "Ojo",
        iconDoubleChevron: "Doble chevrón",
        behaviorTitle: "Comportamiento",
        rehideTitle: "Volver a ocultar automáticamente",
        rehideNever: "Nunca",
        rehideSeconds: "Tras %d s",
        rehideMinute: "Tras 1 min",
        hideAtLaunch: "Ocultar los iconos al abrir la app",
        emptyClick: "Hacer clic en una zona vacía de la barra de menús para mostrar u ocultar",
        emptyClickDetail: "Un clic entre los menús de la app y los iconos equivale a un clic en el icono de Cortina.",
        limits: "Los iconos se ocultan app por app: una app con varios iconos los oculta todos. El reloj, el Wi-Fi, la batería y el Centro de control siempre quedan visibles, y todo aparece mientras otra app usa el micrófono o la cámara.")

    static let sk = ForkMenuCurtainStrings(
        title: "Opona",
        summary: "Skryje vybrané ikony na lište menu: umiestni ich naľavo od ikony Opony a kliknutím na ňu ich skry alebo zobraz.",
        tooltip: "Opona: zobraziť alebo skryť ikony",
        firstHint: "Podrž ⌘ a presuň ikony, ktoré chceš skryť, naľavo od tejto. Potom na ňu klikni, aby si ich skryl alebo zobrazil.",
        needsAccessibility: "Opona potrebuje Prístupnosť, aby videla, kde sú tvoje ikony. Zapni ju v nastaveniach Opony.",
        menuShow: "Zobraziť ikony",
        menuHide: "Skryť ikony",
        menuSettings: "Nastavenia Opony…",
        unavailable: "Opona vyžaduje macOS 27 alebo novší.",
        howToTitle: "Ako to funguje",
        howToBody: "Podrž ⌘ a presuň ikony, ktoré chceš skryť, naľavo od ikony Opony na lište menu. Kliknutie ich skryje alebo zobrazí, kliknutie pravým tlačidlom otvorí jej menu.",
        iconTitle: "Ikona",
        iconChevron: "Šípka",
        iconDot: "Bodka",
        iconEllipsis: "Tri bodky",
        iconEye: "Oko",
        iconDoubleChevron: "Dvojitá šípka",
        behaviorTitle: "Správanie",
        rehideTitle: "Znova automaticky skryť",
        rehideNever: "Nikdy",
        rehideSeconds: "Po %d s",
        rehideMinute: "Po 1 min",
        hideAtLaunch: "Skryť ikony pri spustení appky",
        emptyClick: "Kliknutím na prázdne miesto lišty menu zobraziť alebo skryť",
        emptyClickDetail: "Kliknutie medzi menu appky a ikonami funguje ako kliknutie na ikonu Opony.",
        limits: "Ikony sa skrývajú po appkách: appka s viacerými ikonami skryje všetky. Hodiny, Wi-Fi, batéria a Ovládacie centrum zostávajú vždy viditeľné a všetko sa zobrazí, kým iná appka používa mikrofón alebo kameru.")

    static let de = ForkMenuCurtainStrings(
        title: "Vorhang",
        summary: "Blendet die Menüleistensymbole deiner Wahl aus: Zieh sie links neben das Vorhang-Symbol und klick darauf, um sie aus- oder einzublenden.",
        tooltip: "Vorhang: Symbole ein- oder ausblenden",
        firstHint: "Halte ⌘ gedrückt und zieh die auszublendenden Symbole links neben dieses. Ein Klick darauf blendet sie dann aus oder ein.",
        needsAccessibility: "Der Vorhang braucht die Bedienungshilfen, um zu sehen, wo deine Symbole sind. Schalte sie in den Vorhang-Einstellungen ein.",
        menuShow: "Symbole einblenden",
        menuHide: "Symbole ausblenden",
        menuSettings: "Vorhang-Einstellungen …",
        unavailable: "Der Vorhang braucht macOS 27 oder neuer.",
        howToTitle: "So funktioniert’s",
        howToBody: "Halte ⌘ gedrückt und zieh die auszublendenden Symbole in der Menüleiste links neben das Vorhang-Symbol. Ein Klick darauf blendet sie aus oder ein, ein Rechtsklick öffnet sein Menü.",
        iconTitle: "Symbol",
        iconChevron: "Winkel",
        iconDot: "Punkt",
        iconEllipsis: "Drei Punkte",
        iconEye: "Auge",
        iconDoubleChevron: "Doppelwinkel",
        behaviorTitle: "Verhalten",
        rehideTitle: "Automatisch wieder ausblenden",
        rehideNever: "Nie",
        rehideSeconds: "Nach %d s",
        rehideMinute: "Nach 1 min",
        hideAtLaunch: "Symbole beim Start der App ausblenden",
        emptyClick: "Klick auf eine leere Stelle der Menüleiste blendet ein oder aus",
        emptyClickDetail: "Ein Klick zwischen den App-Menüs und den Symbolen wirkt wie ein Klick auf das Vorhang-Symbol.",
        limits: "Symbole werden pro App ausgeblendet: Eine App mit mehreren Symbolen blendet alle aus. Uhr, WLAN, Batterie und Kontrollzentrum bleiben immer sichtbar, und alles erscheint, solange eine andere App Mikrofon oder Kamera nutzt.")

    static let fr = ForkMenuCurtainStrings(
        title: "Rideau",
        summary: "Cache les icônes de la barre des menus que tu choisis\u{00A0}: place-les à gauche de l’icône du Rideau, puis clique dessus pour les cacher ou les montrer.",
        tooltip: "Rideau\u{00A0}: montrer ou cacher les icônes",
        firstHint: "Garde ⌘ enfoncé et glisse les icônes à cacher à gauche de celle-ci. Clique ensuite dessus pour les cacher ou les montrer.",
        needsAccessibility: "Le Rideau a besoin de l’Accessibilité pour voir où sont tes icônes. Active-la dans les réglages du Rideau.",
        menuShow: "Montrer les icônes",
        menuHide: "Cacher les icônes",
        menuSettings: "Réglages du Rideau…",
        unavailable: "Le Rideau demande macOS 27 ou plus récent.",
        howToTitle: "Comment ça marche",
        howToBody: "Garde ⌘ enfoncé et glisse les icônes à cacher à gauche de l’icône du Rideau, dans la barre des menus. Un clic dessus les cache ou les montre, un clic droit ouvre son menu.",
        iconTitle: "Icône",
        iconChevron: "Chevron",
        iconDot: "Point",
        iconEllipsis: "Trois points",
        iconEye: "Œil",
        iconDoubleChevron: "Double chevron",
        behaviorTitle: "Comportement",
        rehideTitle: "Recacher tout seul",
        rehideNever: "Jamais",
        rehideSeconds: "Après %d\u{00A0}s",
        rehideMinute: "Après 1\u{00A0}min",
        hideAtLaunch: "Cacher les icônes au démarrage de l’app",
        emptyClick: "Cliquer sur un endroit vide de la barre des menus pour montrer ou cacher",
        emptyClickDetail: "Un clic entre les menus de l’app et les icônes fait comme un clic sur l’icône du Rideau.",
        limits: "Les icônes sont cachées app par app\u{00A0}: une app qui en a plusieurs les cache toutes. L’heure, le Wi-Fi, la batterie et le Centre de contrôle restent toujours visibles, et tout réapparaît quand une autre app utilise le micro ou la caméra.")

    static let it = ForkMenuCurtainStrings(
        title: "Tendina",
        summary: "Nasconde le icone della barra dei menu che scegli: mettile a sinistra dell’icona di Tendina, poi fai clic su di essa per nasconderle o mostrarle.",
        tooltip: "Tendina: mostra o nascondi le icone",
        firstHint: "Tieni premuto ⌘ e trascina le icone da nascondere a sinistra di questa. Poi fai clic su di essa per nasconderle o mostrarle.",
        needsAccessibility: "Tendina ha bisogno dell’Accessibilità per vedere dove sono le tue icone. Attivala nelle impostazioni di Tendina.",
        menuShow: "Mostra le icone",
        menuHide: "Nascondi le icone",
        menuSettings: "Impostazioni di Tendina…",
        unavailable: "Tendina richiede macOS 27 o successivo.",
        howToTitle: "Come funziona",
        howToBody: "Tieni premuto ⌘ e trascina le icone da nascondere a sinistra dell’icona di Tendina nella barra dei menu. Un clic le nasconde o le mostra, un clic destro apre il suo menu.",
        iconTitle: "Icona",
        iconChevron: "Freccia",
        iconDot: "Punto",
        iconEllipsis: "Tre puntini",
        iconEye: "Occhio",
        iconDoubleChevron: "Doppia freccia",
        behaviorTitle: "Comportamento",
        rehideTitle: "Nascondi di nuovo automaticamente",
        rehideNever: "Mai",
        rehideSeconds: "Dopo %d s",
        rehideMinute: "Dopo 1 min",
        hideAtLaunch: "Nascondi le icone all’avvio dell’app",
        emptyClick: "Fai clic su uno spazio vuoto della barra dei menu per mostrare o nascondere",
        emptyClickDetail: "Un clic tra i menu dell’app e le icone fa come un clic sull’icona di Tendina.",
        limits: "Le icone vengono nascoste app per app: un’app con più icone le nasconde tutte. Orologio, Wi-Fi, batteria e Centro di Controllo restano sempre visibili, e tutto ricompare mentre un’altra app usa il microfono o la fotocamera.")

    static let ja = ForkMenuCurtainStrings(
        title: "カーテン",
        summary: "選んだメニューバーのアイコンを隠します。カーテンのアイコンの左に置き、クリックすると隠したり表示したりできます。",
        tooltip: "カーテン：アイコンを表示または非表示",
        firstHint: "⌘を押しながら、隠したいアイコンをこのアイコンの左へドラッグします。あとはこれをクリックすると隠したり表示したりできます。",
        needsAccessibility: "アイコンの位置を知るため、カーテンにはアクセシビリティが必要です。カーテンの設定でオンにしてください。",
        menuShow: "アイコンを表示",
        menuHide: "アイコンを隠す",
        menuSettings: "カーテンの設定…",
        unavailable: "カーテンにはmacOS 27以降が必要です。",
        howToTitle: "使い方",
        howToBody: "⌘を押しながら、隠したいアイコンをメニューバーのカーテンのアイコンの左へドラッグします。クリックで隠す・表示を切り替え、右クリックでメニューを開きます。",
        iconTitle: "アイコン",
        iconChevron: "山形",
        iconDot: "点",
        iconEllipsis: "3つの点",
        iconEye: "目",
        iconDoubleChevron: "二重山形",
        behaviorTitle: "動作",
        rehideTitle: "自動的にまた隠す",
        rehideNever: "しない",
        rehideSeconds: "%d秒後",
        rehideMinute: "1分後",
        hideAtLaunch: "アプリの起動時にアイコンを隠す",
        emptyClick: "メニューバーの空いた場所をクリックして表示または非表示",
        emptyClickDetail: "アプリのメニューとアイコンの間をクリックすると、カーテンのアイコンをクリックしたのと同じになります。",
        limits: "アイコンはアプリ単位で隠れます。複数のアイコンを持つアプリはすべて隠れます。時計、Wi-Fi、バッテリー、コントロールセンターは常に表示され、ほかのアプリがマイクやカメラを使っている間はすべて表示されます。")

    static let ko = ForkMenuCurtainStrings(
        title: "커튼",
        summary: "선택한 메뉴 막대 아이콘을 숨깁니다. 커튼 아이콘의 왼쪽에 놓은 다음 클릭하면 숨기거나 보일 수 있습니다.",
        tooltip: "커튼: 아이콘 보기 또는 숨기기",
        firstHint: "⌘를 누른 채 숨길 아이콘을 이 아이콘의 왼쪽으로 드래그하세요. 그런 다음 이것을 클릭하면 숨기거나 보일 수 있습니다.",
        needsAccessibility: "커튼이 아이콘의 위치를 보려면 손쉬운 사용 권한이 필요합니다. 커튼 설정에서 켜세요.",
        menuShow: "아이콘 보기",
        menuHide: "아이콘 숨기기",
        menuSettings: "커튼 설정…",
        unavailable: "커튼을 사용하려면 macOS 27 이상이 필요합니다.",
        howToTitle: "사용 방법",
        howToBody: "⌘를 누른 채 숨길 아이콘을 메뉴 막대에서 커튼 아이콘의 왼쪽으로 드래그하세요. 클릭하면 숨기거나 보이고, 오른쪽 클릭하면 메뉴가 열립니다.",
        iconTitle: "아이콘",
        iconChevron: "꺾쇠",
        iconDot: "점",
        iconEllipsis: "점 세 개",
        iconEye: "눈",
        iconDoubleChevron: "이중 꺾쇠",
        behaviorTitle: "동작",
        rehideTitle: "자동으로 다시 숨기기",
        rehideNever: "안 함",
        rehideSeconds: "%d초 후",
        rehideMinute: "1분 후",
        hideAtLaunch: "앱을 시작할 때 아이콘 숨기기",
        emptyClick: "메뉴 막대의 빈 곳을 클릭해 보기 또는 숨기기",
        emptyClickDetail: "앱 메뉴와 아이콘 사이를 클릭하면 커튼 아이콘을 클릭한 것과 같습니다.",
        limits: "아이콘은 앱 단위로 숨겨집니다. 아이콘이 여러 개인 앱은 모두 숨겨집니다. 시계, Wi-Fi, 배터리, 제어 센터는 항상 보이며, 다른 앱이 마이크나 카메라를 사용하는 동안에는 모두 보입니다.")

    static let uk = ForkMenuCurtainStrings(
        title: "Шторка",
        summary: "Ховає вибрані значки смуги меню: розмістіть їх ліворуч від значка Шторки й натисніть на нього, щоб сховати чи показати їх.",
        tooltip: "Шторка: показати чи сховати значки",
        firstHint: "Утримуючи ⌘, перетягніть значки, які треба сховати, ліворуч від цього. Потім натисніть на нього, щоб сховати чи показати їх.",
        needsAccessibility: "Шторці потрібен Універсальний доступ, щоб бачити, де ваші значки. Увімкніть його в налаштуваннях Шторки.",
        menuShow: "Показати значки",
        menuHide: "Сховати значки",
        menuSettings: "Налаштування Шторки…",
        unavailable: "Для Шторки потрібна macOS 27 або новіша.",
        howToTitle: "Як це працює",
        howToBody: "Утримуючи ⌘, перетягніть значки, які треба сховати, ліворуч від значка Шторки на смузі меню. Натискання ховає або показує їх, правий клік відкриває її меню.",
        iconTitle: "Значок",
        iconChevron: "Шеврон",
        iconDot: "Крапка",
        iconEllipsis: "Три крапки",
        iconEye: "Око",
        iconDoubleChevron: "Подвійний шеврон",
        behaviorTitle: "Поведінка",
        rehideTitle: "Знову ховати автоматично",
        rehideNever: "Ніколи",
        rehideSeconds: "Через %d с",
        rehideMinute: "Через 1 хв",
        hideAtLaunch: "Ховати значки під час запуску програми",
        emptyClick: "Натискання на порожнє місце смуги меню показує або ховає",
        emptyClickDetail: "Натискання між меню програми та значками діє як натискання на значок Шторки.",
        limits: "Значки ховаються за програмами: якщо програма має кілька значків, ховаються всі. Годинник, Wi-Fi, акумулятор і Центр керування завжди видимі, а поки інша програма використовує мікрофон або камеру, видно все.")

    static let zhHans = ForkMenuCurtainStrings(
        title: "幕帘",
        summary: "隐藏你选择的菜单栏图标：把它们放在幕帘图标的左边，然后点按幕帘图标即可隐藏或显示。",
        tooltip: "幕帘：显示或隐藏图标",
        firstHint: "按住 ⌘ 将要隐藏的图标拖到这个图标的左边。之后点按它即可隐藏或显示。",
        needsAccessibility: "幕帘需要辅助功能权限才能看到图标的位置。请在幕帘设置中打开。",
        menuShow: "显示图标",
        menuHide: "隐藏图标",
        menuSettings: "幕帘设置…",
        unavailable: "幕帘需要 macOS 27 或更高版本。",
        howToTitle: "使用方法",
        howToBody: "按住 ⌘ 将要隐藏的图标拖到菜单栏中幕帘图标的左边。点按可隐藏或显示，右键点按可打开它的菜单。",
        iconTitle: "图标",
        iconChevron: "箭头",
        iconDot: "圆点",
        iconEllipsis: "三个点",
        iconEye: "眼睛",
        iconDoubleChevron: "双箭头",
        behaviorTitle: "行为",
        rehideTitle: "自动重新隐藏",
        rehideNever: "从不",
        rehideSeconds: "%d 秒后",
        rehideMinute: "1 分钟后",
        hideAtLaunch: "App 启动时隐藏图标",
        emptyClick: "点按菜单栏的空白处以显示或隐藏",
        emptyClickDetail: "在 App 菜单和图标之间点按，与点按幕帘图标效果相同。",
        limits: "图标按 App 隐藏：有多个图标的 App 会全部隐藏。时钟、Wi-Fi、电池和控制中心始终可见；当其他 App 使用麦克风或摄像头时，所有图标都会显示。")

    static let zhTW = ForkMenuCurtainStrings(
        title: "簾幕",
        summary: "隱藏你選擇的選單列圖像：把它們放在簾幕圖像的左邊，然後按一下簾幕圖像即可隱藏或顯示。",
        tooltip: "簾幕：顯示或隱藏圖像",
        firstHint: "按住 ⌘ 將要隱藏的圖像拖到這個圖像的左邊。之後按一下它即可隱藏或顯示。",
        needsAccessibility: "簾幕需要輔助使用權限才能看到圖像的位置。請在簾幕設定中開啟。",
        menuShow: "顯示圖像",
        menuHide: "隱藏圖像",
        menuSettings: "簾幕設定⋯",
        unavailable: "簾幕需要 macOS 27 或以上版本。",
        howToTitle: "使用方式",
        howToBody: "按住 ⌘ 將要隱藏的圖像拖到選單列中簾幕圖像的左邊。按一下可隱藏或顯示，按右鍵可打開它的選單。",
        iconTitle: "圖像",
        iconChevron: "箭頭",
        iconDot: "圓點",
        iconEllipsis: "三個點",
        iconEye: "眼睛",
        iconDoubleChevron: "雙箭頭",
        behaviorTitle: "行為",
        rehideTitle: "自動重新隱藏",
        rehideNever: "永不",
        rehideSeconds: "%d 秒後",
        rehideMinute: "1 分鐘後",
        hideAtLaunch: "App 啟動時隱藏圖像",
        emptyClick: "按一下選單列的空白處以顯示或隱藏",
        emptyClickDetail: "在 App 選單和圖像之間按一下，與按一下簾幕圖像效果相同。",
        limits: "圖像會依 App 隱藏：有多個圖像的 App 會全部隱藏。時鐘、Wi-Fi、電池和控制中心一律可見；其他 App 使用麥克風或相機時，所有圖像都會顯示。")

    static let zhHK = ForkMenuCurtainStrings(
        title: "簾幕",
        summary: "隱藏你選擇的選單列圖像：把它們放在簾幕圖像的左邊，然後按一下簾幕圖像便可隱藏或顯示。",
        tooltip: "簾幕：顯示或隱藏圖像",
        firstHint: "按住 ⌘ 將要隱藏的圖像拖到這個圖像的左邊。之後按一下它便可隱藏或顯示。",
        needsAccessibility: "簾幕需要輔助使用權限才能看到圖像的位置。請在簾幕設定中開啟。",
        menuShow: "顯示圖像",
        menuHide: "隱藏圖像",
        menuSettings: "簾幕設定⋯",
        unavailable: "簾幕需要 macOS 27 或以上版本。",
        howToTitle: "使用方式",
        howToBody: "按住 ⌘ 將要隱藏的圖像拖到選單列中簾幕圖像的左邊。按一下可隱藏或顯示，按右鍵可打開它的選單。",
        iconTitle: "圖像",
        iconChevron: "箭頭",
        iconDot: "圓點",
        iconEllipsis: "三個點",
        iconEye: "眼睛",
        iconDoubleChevron: "雙箭頭",
        behaviorTitle: "行為",
        rehideTitle: "自動重新隱藏",
        rehideNever: "永不",
        rehideSeconds: "%d 秒後",
        rehideMinute: "1 分鐘後",
        hideAtLaunch: "App 啟動時隱藏圖像",
        emptyClick: "按一下選單列的空白處以顯示或隱藏",
        emptyClickDetail: "在 App 選單和圖像之間按一下，與按一下簾幕圖像效果相同。",
        limits: "圖像會依 App 隱藏：有多個圖像的 App 會全部隱藏。時鐘、Wi-Fi、電池和控制中心一律可見；其他 App 使用麥克風或相機時，所有圖像都會顯示。")
}
