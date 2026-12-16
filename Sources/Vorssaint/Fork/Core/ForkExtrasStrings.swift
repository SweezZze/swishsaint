// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hector Passerat

import Foundation

/// Strings for the Extras page, the fork's own page of the Settings. Same
/// contract as the FeatureStrings structs: memberwise init in declaration
/// order, one static per language.
struct ForkExtrasStrings {
    let pageTitle: String
    let intro: String
    let featuresSection: String
    let gesturesTitle: String
    let gesturesSummary: String
    let dictationTitle: String
    let dictationSummary: String
    let meetingsTitle: String
    let meetingsSummary: String
    let macBackupTitle: String
    let macBackupSummary: String
    let glanceTitle: String
    let glanceSummary: String
    let transcribeTitle: String
    let transcribeSummary: String
    let curtainTitle: String
    let curtainSummary: String
    let pullRequestsTitle: String
    let pullRequestsSummary: String
    let sharedSettings: String
    let aboutSection: String
    let aboutBody: String
    let sourceCode: String
    let officialProject: String


    static func strings(_ language: AppLanguage) -> ForkExtrasStrings {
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
}

extension ForkExtrasStrings {
    static let enUS = ForkExtrasStrings(
        pageTitle: "Extras",
        intro: "Features added by this unofficial version of Vorssaint. Each one has its own switch and stops completely when it is off.",
        featuresSection: "Features",
        gesturesTitle: "Trackpad gestures",
        gesturesSummary: "Two fingers on a title bar to place, close or center a window, and on the Dock to quit an app or empty the Trash.",
        dictationTitle: "Dictation",
        dictationSummary: "Hold a key of your choice, speak, let go: the text is written in any app, where the cursor is. Runs on this Mac with Parakeet, or with Apple’s speech recognition.",
        meetingsTitle: "Meetings",
        meetingsSummary: "Spots a Google Meet and records your video calls on this Mac: the meeting’s window or its display, its sound and your microphone, one folder per meeting.",
        macBackupTitle: "Mac Backup",
        macBackupSummary: "Backs up this Mac to your own storage (a NAS or any S3 service), even with the app closed, shows each backup live in the island, and restores files and folders from any date.",
        glanceTitle: "Glance Focus",
        glanceSummary: "The keyboard follows your gaze: turn your head toward a screen or an area of it, then type. The camera is analyzed on this Mac and nothing is recorded.",
        transcribeTitle: "File Transcription",
        transcribeSummary: "Drop an audio or video file and get its text, with times. Transcribed on this Mac with Parakeet: nothing leaves it.",
        curtainTitle: "Curtain",
        curtainSummary: "Hides the menu bar icons you choose: place them left of Curtain’s icon, then click it to hide or show them.",
        pullRequestsTitle: "Pull Requests",
        pullRequestsSummary: "Shows where the app’s pull requests stand on GitHub, on a page of the island or under every page.",
        sharedSettings: "The gestures pause in the ignored apps and use the gaps set on this page:",
        aboutSection: "About this version",
        aboutBody: "This version follows the official Vorssaint automatically and adds a few features made by friends. It is neither signed by Apple nor made by the Vorssaint team: all credit for the app goes to Vorssaint.",
        sourceCode: "Source code",
        officialProject: "Official Vorssaint"
    )

    static let ptBR = ForkExtrasStrings(
        pageTitle: "Extras",
        intro: "Recursos adicionados por esta versão não oficial do Vorssaint. Cada um tem seu próprio botão e para por completo quando está desligado.",
        featuresSection: "Recursos",
        gesturesTitle: "Gestos do trackpad",
        gesturesSummary: "Dois dedos na barra de título para posicionar, fechar ou centralizar uma janela, e no Dock para encerrar um app ou esvaziar o Lixo.",
        dictationTitle: "Ditado",
        dictationSummary: "Segure uma tecla à sua escolha, fale e solte: o texto é escrito em qualquer app, onde está o cursor. Local com o Parakeet, ou com o reconhecimento de fala da Apple.",
        meetingsTitle: "Reuniões",
        meetingsSummary: "Detecta um Google Meet e grava suas videochamadas neste Mac: a janela da reunião ou a tela dela, o som e o seu microfone, uma pasta por reunião.",
        macBackupTitle: "Backup do Mac",
        macBackupSummary: "Faz backup deste Mac no seu próprio armazenamento (um NAS ou qualquer serviço S3), mesmo com o app fechado, mostra cada backup ao vivo na ilha e restaura arquivos e pastas de qualquer data.",
        glanceTitle: "Foco pelo olhar",
        glanceSummary: "O teclado segue o seu olhar: vire a cabeça para uma tela ou uma área dela e digite. A câmera é analisada neste Mac e nada é gravado.",
        transcribeTitle: "Transcrição de arquivos",
        transcribeSummary: "Solte um arquivo de áudio ou vídeo e receba o texto, com os horários. Transcrito neste Mac com o Parakeet: nada sai dele.",
        curtainTitle: "Cortina",
        curtainSummary: "Oculta os ícones da barra de menus que você escolher: coloque-os à esquerda do ícone da Cortina e clique nele para ocultá-los ou mostrá-los.",
        pullRequestsTitle: "Pull requests",
        pullRequestsSummary: "Mostra o andamento dos pull requests do app no GitHub, em uma página da ilha ou abaixo de cada página.",
        sharedSettings: "Os gestos pausam nos apps ignorados e usam os espaçamentos definidos nesta página:",
        aboutSection: "Sobre esta versão",
        aboutBody: "Esta versão acompanha o Vorssaint oficial automaticamente e adiciona alguns recursos feitos por amigos. Ela não é assinada pela Apple nem feita pela equipe do Vorssaint: todo o crédito do app é do Vorssaint.",
        sourceCode: "Código-fonte",
        officialProject: "Vorssaint oficial"
    )

    static let tr = ForkExtrasStrings(
        pageTitle: "Ekstralar",
        intro: "Vorssaint'in bu resmî olmayan sürümünün eklediği özellikler. Her birinin kendi anahtarı vardır ve kapalıyken tamamen durur.",
        featuresSection: "Özellikler",
        gesturesTitle: "İzleme dörtgeni hareketleri",
        gesturesSummary: "Bir pencereyi yerleştirmek, kapatmak ya da ortalamak için başlık çubuğunda, bir uygulamadan çıkmak ya da Çöp Sepeti'ni boşaltmak için Dock'ta iki parmak.",
        dictationTitle: "Dikte",
        dictationSummary: "Seçtiğiniz bir tuşu basılı tutun, konuşun, bırakın: metin her uygulamada imlecin olduğu yere yazılır. Parakeet ile bu Mac’te yerel olarak ya da Apple’ın konuşma tanımasıyla çalışır.",
        meetingsTitle: "Toplantılar",
        meetingsSummary: "Bir Google Meet’i fark eder ve görüntülü görüşmelerinizi bu Mac’te kaydeder: toplantının penceresi veya ekranı, sesi ve mikrofonunuz; her toplantı için bir klasör.",
        macBackupTitle: "Mac Yedekleme",
        macBackupSummary: "Bu Mac’i kendi depolamanıza (bir NAS ya da herhangi bir S3 hizmeti) uygulama kapalıyken bile yedekler, her yedeklemeyi adada canlı gösterir ve dosyaları ve klasörleri herhangi bir tarihten geri yükler.",
        glanceTitle: "Bakışla Odak",
        glanceSummary: "Klavye bakışınızı izler: başınızı bir ekrana ya da ekranın bir bölümüne çevirin, sonra yazın. Kamera bu Mac’te çözümlenir ve hiçbir şey kaydedilmez.",
        transcribeTitle: "Dosya Dökümü",
        transcribeSummary: "Bir ses veya video dosyası bırakın, metnini zamanlarıyla alın. Bu Mac’te Parakeet ile dökülür: hiçbir şey dışarı çıkmaz.",
        curtainTitle: "Perde",
        curtainSummary: "Seçtiğin menü çubuğu simgelerini gizler: onları Perde simgesinin soluna yerleştir, sonra gizlemek veya göstermek için simgeye tıkla.",
        pullRequestsTitle: "Pull request’ler",
        pullRequestsSummary: "Uygulamanın GitHub’daki pull request’lerinin durumunu adanın bir sayfasında veya her sayfanın altında gösterir.",
        sharedSettings: "Hareketler yok sayılan uygulamalarda duraklar ve bu sayfada ayarlanan boşlukları kullanır:",
        aboutSection: "Bu sürüm hakkında",
        aboutBody: "Bu sürüm resmî Vorssaint'i kendiliğinden izler ve arkadaşların yaptığı birkaç özellik ekler. Apple tarafından imzalanmamıştır ve Vorssaint ekibi tarafından yapılmamıştır: uygulamanın tüm emeği Vorssaint'e aittir.",
        sourceCode: "Kaynak kodu",
        officialProject: "Resmî Vorssaint"
    )

    static let ru = ForkExtrasStrings(
        pageTitle: "Дополнения",
        intro: "Функции, добавленные этой неофициальной версией Vorssaint. У каждой свой переключатель, и выключенная она полностью останавливается.",
        featuresSection: "Функции",
        gesturesTitle: "Жесты трекпада",
        gesturesSummary: "Два пальца на строке заголовка, чтобы разместить, закрыть или отцентрировать окно, и на Dock, чтобы завершить приложение или очистить Корзину.",
        dictationTitle: "Диктовка",
        dictationSummary: "Удерживайте выбранную клавишу, говорите, отпустите: текст появится в любом приложении, там, где курсор. Локально с Parakeet или с распознаванием речи Apple.",
        meetingsTitle: "Встречи",
        meetingsSummary: "Замечает встречу Google Meet и записывает ваши видеозвонки на этом Mac: окно встречи или его экран, звук и ваш микрофон, по папке на каждую встречу.",
        macBackupTitle: "Резервное копирование Mac",
        macBackupSummary: "Создаёт резервные копии этого Mac в вашем собственном хранилище (NAS или любой сервис S3), даже когда приложение закрыто, показывает каждое копирование вживую на острове и восстанавливает файлы и папки на любую дату.",
        glanceTitle: "Фокус взглядом",
        glanceSummary: "Клавиатура следует за взглядом: поверните голову к экрану или его части и печатайте. Изображение с камеры анализируется на этом Mac, ничего не записывается.",
        transcribeTitle: "Расшифровка файлов",
        transcribeSummary: "Перетащите аудио- или видеофайл и получите текст с отметками времени. Расшифровка на этом Mac с Parakeet: ничего не уходит наружу.",
        curtainTitle: "Шторка",
        curtainSummary: "Скрывает выбранные значки строки меню: поместите их левее значка Шторки и нажмите на него, чтобы скрыть или показать их.",
        pullRequestsTitle: "Pull requests",
        pullRequestsSummary: "Показывает состояние pull requests приложения на GitHub: на странице островка или под каждой страницей.",
        sharedSettings: "Жесты приостанавливаются в игнорируемых приложениях и используют отступы, заданные на этой странице:",
        aboutSection: "Об этой версии",
        aboutBody: "Эта версия автоматически следует за официальным Vorssaint и добавляет несколько функций, сделанных друзьями. Она не подписана Apple и не создана командой Vorssaint: все заслуги за приложение принадлежат Vorssaint.",
        sourceCode: "Исходный код",
        officialProject: "Официальный Vorssaint"
    )

    static let es = ForkExtrasStrings(
        pageTitle: "Extras",
        intro: "Funciones añadidas por esta versión no oficial de Vorssaint. Cada una tiene su propio interruptor y se detiene por completo cuando está desactivada.",
        featuresSection: "Funciones",
        gesturesTitle: "Gestos del trackpad",
        gesturesSummary: "Dos dedos en la barra de título para colocar, cerrar o centrar una ventana, y en el Dock para salir de una app o vaciar la Papelera.",
        dictationTitle: "Dictado",
        dictationSummary: "Mantén la tecla que elijas, habla y suéltala: el texto se escribe en cualquier app, donde está el cursor. En local con Parakeet o con el reconocimiento de voz de Apple.",
        meetingsTitle: "Reuniones",
        meetingsSummary: "Detecta un Google Meet y graba tus videollamadas en este Mac: la ventana de la reunión o su pantalla, su sonido y tu micrófono, una carpeta por reunión.",
        macBackupTitle: "Copia de seguridad del Mac",
        macBackupSummary: "Hace copias de seguridad de este Mac en tu propio almacenamiento (un NAS o cualquier servicio S3), incluso con la app cerrada, muestra cada copia en directo en la isla y restaura archivos y carpetas de cualquier fecha.",
        glanceTitle: "Foco con la mirada",
        glanceSummary: "El teclado sigue tu mirada: gira la cabeza hacia una pantalla o una zona de ella y escribe. La cámara se analiza en este Mac y no se graba nada.",
        transcribeTitle: "Transcripción de archivos",
        transcribeSummary: "Suelta un archivo de audio o vídeo y obtén su texto, con los tiempos. Transcrito en este Mac con Parakeet: nada sale de él.",
        curtainTitle: "Cortina",
        curtainSummary: "Oculta los iconos de la barra de menús que elijas: colócalos a la izquierda del icono de Cortina y haz clic en él para ocultarlos o mostrarlos.",
        pullRequestsTitle: "Pull requests",
        pullRequestsSummary: "Muestra cómo van las pull requests de la app en GitHub, en una página de la isla o debajo de cada página.",
        sharedSettings: "Los gestos se pausan en las apps ignoradas y usan los márgenes definidos en esta página:",
        aboutSection: "Acerca de esta versión",
        aboutBody: "Esta versión sigue al Vorssaint oficial automáticamente y añade algunas funciones hechas por amigos. No está firmada por Apple ni la hace el equipo de Vorssaint: todo el mérito de la app es de Vorssaint.",
        sourceCode: "Código fuente",
        officialProject: "Vorssaint oficial"
    )

    static let sk = ForkExtrasStrings(
        pageTitle: "Doplnky",
        intro: "Funkcie pridané touto neoficiálnou verziou Vorssaint. Každá má vlastný prepínač a po vypnutí sa úplne zastaví.",
        featuresSection: "Funkcie",
        gesturesTitle: "Gestá trackpadu",
        gesturesSummary: "Dva prsty na titulkovom pruhu na umiestnenie, zatvorenie alebo vycentrovanie okna a na Docku na ukončenie aplikácie alebo vyprázdnenie Koša.",
        dictationTitle: "Diktovanie",
        dictationSummary: "Podržte zvolený kláves, hovorte, pustite: text sa napíše v ľubovoľnej apke tam, kde je kurzor. Lokálne s Parakeet alebo s rozpoznávaním reči od Apple.",
        meetingsTitle: "Stretnutia",
        meetingsSummary: "Rozpozná Google Meet a nahráva vaše videohovory na tomto Macu: okno stretnutia alebo jeho obrazovku, zvuk a váš mikrofón, jeden priečinok na každé stretnutie.",
        macBackupTitle: "Záloha Macu",
        macBackupSummary: "Zálohuje tento Mac do vášho vlastného úložiska (NAS alebo ľubovoľná služba S3), aj keď je apka zatvorená, ukazuje každú zálohu naživo na ostrove a obnovuje súbory a priečinky k ľubovoľnému dátumu.",
        glanceTitle: "Fokus pohľadom",
        glanceSummary: "Klávesnica sleduje váš pohľad: otočte hlavu k obrazovke alebo k jej časti a píšte. Kamera sa analyzuje na tomto Macu a nič sa nenahráva.",
        transcribeTitle: "Prepis súborov",
        transcribeSummary: "Pustite zvukový alebo video súbor a dostanete jeho text s časmi. Prepisuje sa na tomto Macu pomocou Parakeetu: nič ho neopustí.",
        curtainTitle: "Opona",
        curtainSummary: "Skryje vybrané ikony na lište menu: umiestni ich naľavo od ikony Opony a kliknutím na ňu ich skry alebo zobraz.",
        pullRequestsTitle: "Pull requesty",
        pullRequestsSummary: "Ukazuje stav pull requestov aplikácie na GitHube na stránke ostrova alebo pod každou stránkou.",
        sharedSettings: "Gestá sa pozastavia v ignorovaných aplikáciách a používajú medzery nastavené na tejto stránke:",
        aboutSection: "O tejto verzii",
        aboutBody: "Táto verzia automaticky sleduje oficiálny Vorssaint a pridáva niekoľko funkcií od priateľov. Nie je podpísaná spoločnosťou Apple ani vytvorená tímom Vorssaint: všetka zásluha za aplikáciu patrí Vorssaint.",
        sourceCode: "Zdrojový kód",
        officialProject: "Oficiálny Vorssaint"
    )

    static let de = ForkExtrasStrings(
        pageTitle: "Extras",
        intro: "Funktionen, die diese inoffizielle Version von Vorssaint hinzufügt. Jede hat ihren eigenen Schalter und hält ausgeschaltet vollständig an.",
        featuresSection: "Funktionen",
        gesturesTitle: "Trackpad-Gesten",
        gesturesSummary: "Zwei Finger auf der Titelleiste, um ein Fenster anzuordnen, zu schließen oder zu zentrieren, und im Dock, um eine App zu beenden oder den Papierkorb zu leeren.",
        dictationTitle: "Diktieren",
        dictationSummary: "Eine Taste deiner Wahl halten, sprechen, loslassen: Der Text erscheint in jeder App dort, wo der Cursor steht. Lokal mit Parakeet oder mit Apples Spracherkennung.",
        meetingsTitle: "Besprechungen",
        meetingsSummary: "Erkennt ein Google Meet und nimmt deine Videoanrufe auf diesem Mac auf: das Fenster der Besprechung oder seinen Bildschirm, den Ton und dein Mikrofon, ein Ordner pro Besprechung.",
        macBackupTitle: "Mac-Backup",
        macBackupSummary: "Sichert diesen Mac auf deinen eigenen Speicher (ein NAS oder einen beliebigen S3-Dienst), auch bei geschlossener App, zeigt jede Sicherung live in der Insel und stellt Dateien und Ordner von jedem beliebigen Datum wieder her.",
        glanceTitle: "Blickfokus",
        glanceSummary: "Die Tastatur folgt deinem Blick: Dreh den Kopf zu einem Bildschirm oder einem Bereich davon und tippe los. Die Kamera wird auf diesem Mac ausgewertet, nichts wird aufgezeichnet.",
        transcribeTitle: "Datei-Transkription",
        transcribeSummary: "Zieh eine Audio- oder Videodatei herein und erhalte ihren Text mit Zeitmarken. Transkribiert auf diesem Mac mit Parakeet: Nichts verlässt ihn.",
        curtainTitle: "Vorhang",
        curtainSummary: "Blendet die Menüleistensymbole deiner Wahl aus: Zieh sie links neben das Vorhang-Symbol und klick darauf, um sie aus- oder einzublenden.",
        pullRequestsTitle: "Pull Requests",
        pullRequestsSummary: "Zeigt den Stand der Pull Requests der App auf GitHub, auf einer Seite der Insel oder unter jeder Seite.",
        sharedSettings: "Die Gesten pausieren in den ignorierten Apps und nutzen die auf dieser Seite eingestellten Abstände:",
        aboutSection: "Über diese Version",
        aboutBody: "Diese Version folgt dem offiziellen Vorssaint automatisch und fügt einige von Freunden gebaute Funktionen hinzu. Sie ist weder von Apple signiert noch vom Vorssaint-Team: Alle Anerkennung für die App gebührt Vorssaint.",
        sourceCode: "Quellcode",
        officialProject: "Offizielles Vorssaint"
    )

    static let fr = ForkExtrasStrings(
        pageTitle: "Extras",
        intro: "Les fonctions ajoutées par cette version non officielle de Vorssaint. Chacune a son interrupteur et s’arrête complètement quand elle est coupée.",
        featuresSection: "Fonctions",
        gesturesTitle: "Gestes du trackpad",
        gesturesSummary: "Deux doigts sur une barre de titre pour ranger, fermer ou centrer une fenêtre, et sur le Dock pour quitter une app ou vider la Corbeille.",
        dictationTitle: "Dictée vocale",
        dictationSummary: "Maintenez la touche de votre choix, parlez, relâchez : le texte s’écrit dans n’importe quelle app, là où se trouve le curseur. En local avec Parakeet, ou avec la reconnaissance vocale d’Apple.",
        meetingsTitle: "Réunions",
        meetingsSummary: "Repère un Google Meet et enregistre vos visios sur ce Mac\u{00A0}: la fenêtre de la réunion ou son écran, le son et votre micro, un dossier par réunion.",
        macBackupTitle: "Sauvegarde du Mac",
        macBackupSummary: "Sauvegarde ce Mac sur votre propre stockage (un NAS ou n’importe quel service S3), même app fermée, montre chaque sauvegarde en direct dans l’île, et restaure fichiers et dossiers à n’importe quelle date.",
        glanceTitle: "Focus au regard",
        glanceSummary: "Le clavier suit votre regard\u{00A0}: tournez la tête vers un écran ou une zone, puis tapez. La caméra est analysée sur ce Mac, rien n’est enregistré.",
        transcribeTitle: "Transcription de fichiers",
        transcribeSummary: "Dépose un fichier audio ou vidéo et récupère son texte, horodaté. Transcrit sur ce Mac avec Parakeet : rien ne sort du Mac.",
        curtainTitle: "Rideau",
        curtainSummary: "Cache les icônes de la barre des menus que tu choisis\u{00A0}: place-les à gauche de l’icône du Rideau, puis clique dessus pour les cacher ou les montrer.",
        pullRequestsTitle: "Pull requests",
        pullRequestsSummary: "Montre où en sont les pull requests de l’app sur GitHub, dans une page de l’île ou en bas de chaque page.",
        sharedSettings: "Les gestes se mettent en pause dans les apps ignorées et utilisent les espacements réglés sur cette page :",
        aboutSection: "À propos de cette version",
        aboutBody: "Cette version suit le Vorssaint officiel automatiquement et ajoute quelques fonctions faites entre amis. Elle n’est ni signée par Apple ni faite par l’équipe de Vorssaint : tout le mérite de l’app revient à Vorssaint.",
        sourceCode: "Code source",
        officialProject: "Vorssaint officiel"
    )

    static let it = ForkExtrasStrings(
        pageTitle: "Extra",
        intro: "Le funzioni aggiunte da questa versione non ufficiale di Vorssaint. Ognuna ha il suo interruttore e si ferma del tutto quando è spenta.",
        featuresSection: "Funzioni",
        gesturesTitle: "Gesti del trackpad",
        gesturesSummary: "Due dita sulla barra del titolo per sistemare, chiudere o centrare una finestra, e sul Dock per uscire da un’app o svuotare il Cestino.",
        dictationTitle: "Dettatura",
        dictationSummary: "Tieni premuto un tasto a tua scelta, parla, rilascia: il testo viene scritto in qualsiasi app, dove si trova il cursore. In locale con Parakeet o con il riconoscimento vocale di Apple.",
        meetingsTitle: "Riunioni",
        meetingsSummary: "Riconosce un Google Meet e registra le tue videochiamate su questo Mac: la finestra della riunione o il suo schermo, l’audio e il tuo microfono, una cartella per riunione.",
        macBackupTitle: "Backup del Mac",
        macBackupSummary: "Esegue il backup di questo Mac sul tuo spazio di archiviazione (un NAS o qualsiasi servizio S3), anche ad app chiusa, mostra ogni backup in diretta nell’isola e ripristina file e cartelle di qualsiasi data.",
        glanceTitle: "Focus con lo sguardo",
        glanceSummary: "La tastiera segue il tuo sguardo: gira la testa verso uno schermo o una sua zona, poi scrivi. La fotocamera viene analizzata su questo Mac e non viene registrato nulla.",
        transcribeTitle: "Trascrizione di file",
        transcribeSummary: "Trascina un file audio o video e ottieni il suo testo, con i tempi. Trascritto su questo Mac con Parakeet: niente esce dal Mac.",
        curtainTitle: "Tendina",
        curtainSummary: "Nasconde le icone della barra dei menu che scegli: mettile a sinistra dell’icona di Tendina, poi fai clic su di essa per nasconderle o mostrarle.",
        pullRequestsTitle: "Pull request",
        pullRequestsSummary: "Mostra a che punto sono le pull request dell’app su GitHub, in una pagina dell’isola o sotto ogni pagina.",
        sharedSettings: "I gesti si mettono in pausa nelle app ignorate e usano gli spazi impostati in questa pagina:",
        aboutSection: "Informazioni su questa versione",
        aboutBody: "Questa versione segue automaticamente il Vorssaint ufficiale e aggiunge alcune funzioni fatte da amici. Non è firmata da Apple né realizzata dal team di Vorssaint: tutto il merito dell’app va a Vorssaint.",
        sourceCode: "Codice sorgente",
        officialProject: "Vorssaint ufficiale"
    )

    static let ja = ForkExtrasStrings(
        pageTitle: "エクストラ",
        intro: "この Vorssaint 非公式版が追加した機能です。それぞれに専用のスイッチがあり、オフにすると完全に停止します。",
        featuresSection: "機能",
        gesturesTitle: "トラックパッドジェスチャ",
        gesturesSummary: "タイトルバー上の2本指でウインドウを配置・閉じる・中央に移動し、Dock 上でアプリを終了したりゴミ箱を空にしたりします。",
        dictationTitle: "音声入力",
        dictationSummary: "好きなキーを押したまま話して離すと、どのアプリでもカーソルの位置に文字が入力されます。ParakeetでこのMac上で、またはAppleの音声認識で動作します。",
        meetingsTitle: "ミーティング",
        meetingsSummary: "Google Meet を見つけ、このMacでビデオ通話を録画します。ミーティングのウインドウまたはそのディスプレイ、音声、あなたのマイクを、ミーティングごとに1つのフォルダに保存します。",
        macBackupTitle: "Macのバックアップ",
        macBackupSummary: "このMacを自分のストレージ（NASまたは任意のS3サービス）にバックアップします。アプリを閉じていても動作し、各バックアップをアイランドにリアルタイムで表示し、任意の日付のファイルやフォルダを復元できます。",
        glanceTitle: "視線フォーカス",
        glanceSummary: "キーボードが視線を追います。画面やその一部に顔を向けて、そのまま入力できます。カメラはこのMac上で解析され、何も記録されません。",
        transcribeTitle: "ファイルの文字起こし",
        transcribeSummary: "オーディオやビデオのファイルをドロップすると、タイムスタンプ付きのテキストが得られます。Parakeet でこのMac上で文字起こしされ、何も外部に送信されません。",
        curtainTitle: "カーテン",
        curtainSummary: "選んだメニューバーのアイコンを隠します。カーテンのアイコンの左に置き、クリックすると隠したり表示したりできます。",
        pullRequestsTitle: "プルリクエスト",
        pullRequestsSummary: "アプリのプルリクエストのGitHubでの状況を、アイランドの専用ページまたはすべてのページの下に表示します。",
        sharedSettings: "ジェスチャは無視するアプリでは一時停止し、このページで設定した間隔を使います:",
        aboutSection: "このバージョンについて",
        aboutBody: "このバージョンは公式の Vorssaint に自動で追従し、友人たちが作った機能をいくつか追加しています。Apple による署名はなく、Vorssaint チームが作ったものでもありません。アプリの功績はすべて Vorssaint にあります。",
        sourceCode: "ソースコード",
        officialProject: "公式 Vorssaint"
    )

    static let ko = ForkExtrasStrings(
        pageTitle: "추가 기능",
        intro: "이 Vorssaint 비공식 버전이 추가한 기능입니다. 각각 자체 스위치가 있으며 끄면 완전히 멈춥니다.",
        featuresSection: "기능",
        gesturesTitle: "트랙패드 제스처",
        gesturesSummary: "제목 막대에서 두 손가락으로 윈도우를 배치·닫기·가운데 정렬하고, Dock에서 앱을 종료하거나 휴지통을 비웁니다.",
        dictationTitle: "받아쓰기",
        dictationSummary: "원하는 키를 누른 채 말하고 떼면, 어느 앱에서든 커서 위치에 텍스트가 입력됩니다. Parakeet으로 이 Mac에서 로컬로, 또는 Apple 음성 인식으로 작동합니다.",
        meetingsTitle: "회의",
        meetingsSummary: "Google Meet을 알아보고 이 Mac에서 화상 통화를 녹화합니다. 회의 윈도우 또는 그 디스플레이, 소리, 내 마이크를 회의마다 하나의 폴더에 저장합니다.",
        macBackupTitle: "Mac 백업",
        macBackupSummary: "이 Mac을 자신의 저장 공간(NAS 또는 모든 S3 서비스)에 백업합니다. 앱이 닫혀 있어도 작동하며, 각 백업을 아일랜드에 실시간으로 표시하고, 원하는 날짜의 파일과 폴더를 복원합니다.",
        glanceTitle: "시선 포커스",
        glanceSummary: "키보드가 시선을 따라갑니다. 화면이나 화면의 한 영역으로 고개를 돌린 뒤 입력하세요. 카메라는 이 Mac에서 분석되며 아무것도 기록되지 않습니다.",
        transcribeTitle: "파일 받아쓰기",
        transcribeSummary: "오디오나 비디오 파일을 놓으면 시간이 표시된 텍스트를 얻습니다. 이 Mac에서 Parakeet으로 받아쓰며 아무것도 밖으로 나가지 않습니다.",
        curtainTitle: "커튼",
        curtainSummary: "선택한 메뉴 막대 아이콘을 숨깁니다. 커튼 아이콘의 왼쪽에 놓은 다음 클릭하면 숨기거나 보일 수 있습니다.",
        pullRequestsTitle: "풀 리퀘스트",
        pullRequestsSummary: "앱의 풀 리퀘스트가 GitHub에서 어떤 상태인지 아일랜드의 페이지나 모든 페이지 아래에 보여줍니다.",
        sharedSettings: "제스처는 무시하는 앱에서 일시 정지되며 이 페이지에서 설정한 간격을 사용합니다:",
        aboutSection: "이 버전에 관하여",
        aboutBody: "이 버전은 공식 Vorssaint를 자동으로 따라가며 친구들이 만든 몇 가지 기능을 더합니다. Apple의 서명도 없고 Vorssaint 팀이 만든 것도 아닙니다. 앱의 모든 공로는 Vorssaint에 있습니다.",
        sourceCode: "소스 코드",
        officialProject: "공식 Vorssaint"
    )

    static let uk = ForkExtrasStrings(
        pageTitle: "Додатки",
        intro: "Функції, додані цією неофіційною версією Vorssaint. Кожна має власний перемикач і вимкнена повністю зупиняється.",
        featuresSection: "Функції",
        gesturesTitle: "Жести трекпада",
        gesturesSummary: "Два пальці на рядку заголовка, щоб розмістити, закрити або вирівняти вікно по центру, і на Dock, щоб завершити застосунок або очистити Кошик.",
        dictationTitle: "Диктування",
        dictationSummary: "Утримуйте вибрану клавішу, говоріть, відпустіть: текст з’явиться в будь-якій програмі, там, де курсор. Локально з Parakeet або з розпізнаванням мовлення Apple.",
        meetingsTitle: "Зустрічі",
        meetingsSummary: "Помічає зустріч Google Meet і записує ваші відеодзвінки на цьому Mac: вікно зустрічі або його екран, звук і ваш мікрофон, по папці на кожну зустріч.",
        macBackupTitle: "Резервне копіювання Mac",
        macBackupSummary: "Створює резервні копії цього Mac у вашому власному сховищі (NAS або будь-який сервіс S3), навіть коли програму закрито, показує кожне копіювання наживо на острові та відновлює файли й папки на будь-яку дату.",
        glanceTitle: "Фокус поглядом",
        glanceSummary: "Клавіатура стежить за вашим поглядом: поверніть голову до екрана або його частини й друкуйте. Зображення з камери аналізується на цьому Mac, нічого не записується.",
        transcribeTitle: "Розшифрування файлів",
        transcribeSummary: "Перетягніть аудіо- чи відеофайл і отримайте текст із позначками часу. Розшифровується на цьому Mac за допомогою Parakeet: ніщо не виходить назовні.",
        curtainTitle: "Шторка",
        curtainSummary: "Ховає вибрані значки смуги меню: розмістіть їх ліворуч від значка Шторки й натисніть на нього, щоб сховати чи показати їх.",
        pullRequestsTitle: "Pull requests",
        pullRequestsSummary: "Показує стан pull requests програми на GitHub: на сторінці острівця або під кожною сторінкою.",
        sharedSettings: "Жести призупиняються в ігнорованих застосунках і використовують відступи, задані на цій сторінці:",
        aboutSection: "Про цю версію",
        aboutBody: "Ця версія автоматично стежить за офіційним Vorssaint і додає кілька функцій, зроблених друзями. Вона не підписана Apple і не створена командою Vorssaint: уся заслуга за застосунок належить Vorssaint.",
        sourceCode: "Вихідний код",
        officialProject: "Офіційний Vorssaint"
    )

    static let zhHans = ForkExtrasStrings(
        pageTitle: "附加功能",
        intro: "这个 Vorssaint 非官方版本添加的功能。每个功能都有自己的开关，关闭后会完全停止。",
        featuresSection: "功能",
        gesturesTitle: "触控板手势",
        gesturesSummary: "在标题栏上用两指放置、关闭或居中窗口，在程序坞上用两指退出 App 或清倒废纸篓。",
        dictationTitle: "语音听写",
        dictationSummary: "按住你选择的按键说话，松开后文字会写在任何 App 的光标位置。可在这台 Mac 上用 Parakeet 本地运行，也可使用 Apple 的语音识别。",
        meetingsTitle: "会议",
        meetingsSummary: "发现 Google Meet 会议，并在这台 Mac 上录制你的视频通话：会议的窗口或其所在显示器、声音和你的麦克风，每场会议一个文件夹。",
        macBackupTitle: "Mac 备份",
        macBackupSummary: "将这台 Mac 备份到你自己的存储（NAS 或任意 S3 服务），即使 App 已关闭也会进行，在灵动岛中实时显示每次备份，并可恢复任意日期的文件和文件夹。",
        glanceTitle: "目光焦点",
        glanceSummary: "键盘跟随你的目光：把头转向一块屏幕或其中一个区域，然后直接输入。摄像头画面在这台 Mac 上分析，不会录制任何内容。",
        transcribeTitle: "文件转写",
        transcribeSummary: "拖入音频或视频文件，得到带时间戳的文字。在这台 Mac 上用 Parakeet 转写：不会有任何内容离开它。",
        curtainTitle: "幕帘",
        curtainSummary: "隐藏你选择的菜单栏图标：把它们放在幕帘图标的左边，然后点按幕帘图标即可隐藏或显示。",
        pullRequestsTitle: "拉取请求",
        pullRequestsSummary: "在灵动岛的独立页面或每个页面下方显示本应用的拉取请求在 GitHub 上的进度。",
        sharedSettings: "手势会在被忽略的 App 中暂停，并使用此页面设置的间距：",
        aboutSection: "关于此版本",
        aboutBody: "此版本会自动跟随官方 Vorssaint，并添加一些朋友们做的功能。它既没有 Apple 签名，也不是 Vorssaint 团队制作的：这个 App 的全部功劳归于 Vorssaint。",
        sourceCode: "源代码",
        officialProject: "官方 Vorssaint"
    )

    static let zhTW = ForkExtrasStrings(
        pageTitle: "額外功能",
        intro: "這個 Vorssaint 非官方版本加入的功能。每個功能都有自己的開關，關閉後會完全停止。",
        featuresSection: "功能",
        gesturesTitle: "觸控式軌跡板手勢",
        gesturesSummary: "在標題列上用兩指放置、關閉或置中視窗，在 Dock 上用兩指結束 App 或清空垃圾桶。",
        dictationTitle: "語音聽寫",
        dictationSummary: "按住你選擇的按鍵說話，放開後文字會寫在任何 App 的游標位置。可在這台 Mac 上用 Parakeet 本機執行，或使用 Apple 的語音辨識。",
        meetingsTitle: "會議",
        meetingsSummary: "發現 Google Meet 會議，並在這台 Mac 上錄製你的視訊通話：會議的視窗或其所在顯示器、聲音和你的麥克風，每場會議一個資料夾。",
        macBackupTitle: "Mac 備份",
        macBackupSummary: "將這台 Mac 備份到你自己的儲存空間（NAS 或任何 S3 服務），即使 App 已關閉也會進行，在動態島中即時顯示每次備份，並可回復任何日期的檔案和資料夾。",
        glanceTitle: "目光焦點",
        glanceSummary: "鍵盤跟隨你的目光：把頭轉向一個螢幕或其中一個區域，然後直接輸入。相機畫面在這台 Mac 上分析，不會錄製任何內容。",
        transcribeTitle: "檔案轉寫",
        transcribeSummary: "拖入音訊或影片檔案，取得附時間戳記的文字。在這台 Mac 上以 Parakeet 轉寫：不會有任何內容離開它。",
        curtainTitle: "簾幕",
        curtainSummary: "隱藏你選擇的選單列圖像：把它們放在簾幕圖像的左邊，然後按一下簾幕圖像即可隱藏或顯示。",
        pullRequestsTitle: "拉取請求",
        pullRequestsSummary: "在動態島的獨立頁面或每個頁面下方顯示本 App 的拉取請求在 GitHub 上的進度。",
        sharedSettings: "手勢會在被忽略的 App 中暫停，並使用此頁面設定的間距：",
        aboutSection: "關於此版本",
        aboutBody: "此版本會自動跟隨官方 Vorssaint，並加入幾個朋友做的功能。它沒有 Apple 簽署，也不是 Vorssaint 團隊製作的：這個 App 的所有功勞都屬於 Vorssaint。",
        sourceCode: "原始碼",
        officialProject: "官方 Vorssaint"
    )

    static let zhHK = ForkExtrasStrings(
        pageTitle: "額外功能",
        intro: "這個 Vorssaint 非官方版本加入的功能。每個功能都有自己的開關，關閉後會完全停止。",
        featuresSection: "功能",
        gesturesTitle: "觸控板手勢",
        gesturesSummary: "在標題列上用兩指放置、關閉或置中視窗，在 Dock 上用兩指結束 App 或清空垃圾桶。",
        dictationTitle: "語音聽寫",
        dictationSummary: "按住你揀選的按鍵說話，放開後文字會寫在任何 App 的游標位置。可在這台 Mac 上用 Parakeet 本機執行，或使用 Apple 的語音辨識。",
        meetingsTitle: "會議",
        meetingsSummary: "發現 Google Meet 會議，並在這部 Mac 上錄製你的視像通話：會議的視窗或其所在顯示器、聲音和你的咪高風，每個會議一個資料夾。",
        macBackupTitle: "Mac 備份",
        macBackupSummary: "將這部 Mac 備份到你自己的儲存空間（NAS 或任何 S3 服務），即使 App 已關閉亦會進行，在動態島中即時顯示每次備份，並可還原任何日期的檔案和資料夾。",
        glanceTitle: "目光焦點",
        glanceSummary: "鍵盤跟隨你的目光：把頭轉向一個螢幕或其中一個區域，然後直接輸入。相機畫面在這部 Mac 上分析，不會錄製任何內容。",
        transcribeTitle: "檔案轉寫",
        transcribeSummary: "拖入音訊或影片檔案，取得附時間戳記的文字。在這部 Mac 上以 Parakeet 轉寫：不會有任何內容離開它。",
        curtainTitle: "簾幕",
        curtainSummary: "隱藏你選擇的選單列圖像：把它們放在簾幕圖像的左邊，然後按一下簾幕圖像便可隱藏或顯示。",
        pullRequestsTitle: "拉取請求",
        pullRequestsSummary: "在動態島的獨立頁面或每個頁面下方顯示本 App 的拉取請求在 GitHub 上的進度。",
        sharedSettings: "手勢會在被忽略的 App 中暫停，並使用此頁面設定的間距：",
        aboutSection: "關於此版本",
        aboutBody: "此版本會自動跟隨官方 Vorssaint，並加入幾個朋友做的功能。它沒有 Apple 簽署，也不是 Vorssaint 團隊製作的：這個 App 的所有功勞都歸 Vorssaint。",
        sourceCode: "原始碼",
        officialProject: "官方 Vorssaint"
    )
}
