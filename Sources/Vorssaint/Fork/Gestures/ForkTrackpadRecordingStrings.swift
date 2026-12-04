// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

/// Strings for the gestures' diagnostic recording. Same contract as the
/// FeatureStrings structs: memberwise init in declaration order, one static
/// per language.
struct ForkTrackpadRecordingStrings {
    let title: String
    let caption: String
    let start: String
    let recordingFormat: String
    let finishNow: String
    let copied: String
    let copyAgain: String

    func recording(_ seconds: Int) -> String { String(format: recordingFormat, seconds) }

    static func strings(_ language: AppLanguage) -> ForkTrackpadRecordingStrings {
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

extension ForkTrackpadRecordingStrings {
    static let enUS = ForkTrackpadRecordingStrings(
        title: "Gesture diagnostic",
        caption: "Records for 30 seconds what the gestures receive while you try them, then copies a report to send to whoever helps you. It holds no typed text, no window title and no content, only the names of the apps where gestures began.",
        start: "Record a diagnostic",
        recordingFormat: "Recording: try your gestures now (%d s)",
        finishNow: "Finish now",
        copied: "Report copied. Paste it in a message to whoever helps you.",
        copyAgain: "Copy again"
    )

    static let ptBR = ForkTrackpadRecordingStrings(
        title: "Diagnóstico dos gestos",
        caption: "Grava por 30 segundos o que os gestos recebem enquanto você os testa e depois copia um relatório para enviar a quem te ajuda. Não contém texto digitado, títulos de janelas nem conteúdo, só os nomes dos apps onde os gestos começaram.",
        start: "Gravar um diagnóstico",
        recordingFormat: "Gravando: faça seus gestos agora (%d s)",
        finishNow: "Terminar agora",
        copied: "Relatório copiado. Cole-o numa mensagem para quem te ajuda.",
        copyAgain: "Copiar de novo"
    )

    static let tr = ForkTrackpadRecordingStrings(
        title: "Hareket tanılaması",
        caption: "Hareketleri denerken 30 saniye boyunca neler alındığını kaydeder, ardından size yardım eden kişiye göndermeniz için bir rapor kopyalar. Yazılan metin, pencere başlığı veya içerik içermez; yalnızca hareketlerin başladığı uygulamaların adlarını içerir.",
        start: "Tanılama kaydet",
        recordingFormat: "Kaydediliyor: hareketlerinizi şimdi deneyin (%d sn)",
        finishNow: "Şimdi bitir",
        copied: "Rapor kopyalandı. Size yardım eden kişiye bir mesajla yapıştırın.",
        copyAgain: "Yeniden kopyala"
    )

    static let ru = ForkTrackpadRecordingStrings(
        title: "Диагностика жестов",
        caption: "30 секунд записывает, что получают жесты, пока вы их пробуете, затем копирует отчёт, чтобы отправить тому, кто вам помогает. В нём нет набранного текста, заголовков окон и содержимого, только названия приложений, где начинались жесты.",
        start: "Записать диагностику",
        recordingFormat: "Запись: попробуйте жесты сейчас (%d с)",
        finishNow: "Закончить сейчас",
        copied: "Отчёт скопирован. Вставьте его в сообщение тому, кто вам помогает.",
        copyAgain: "Скопировать снова"
    )

    static let es = ForkTrackpadRecordingStrings(
        title: "Diagnóstico de gestos",
        caption: "Graba durante 30 segundos lo que reciben los gestos mientras los pruebas y luego copia un informe para enviarlo a quien te ayuda. No contiene texto escrito, títulos de ventanas ni contenido, solo los nombres de las apps donde empezaron los gestos.",
        start: "Grabar un diagnóstico",
        recordingFormat: "Grabando: prueba tus gestos ahora (%d s)",
        finishNow: "Terminar ahora",
        copied: "Informe copiado. Pégalo en un mensaje para quien te ayuda.",
        copyAgain: "Copiar de nuevo"
    )

    static let sk = ForkTrackpadRecordingStrings(
        title: "Diagnostika gest",
        caption: "Počas 30 sekúnd zaznamenáva, čo gestá prijímajú, kým ich skúšate, a potom skopíruje správu, ktorú pošlete tomu, kto vám pomáha. Neobsahuje napísaný text, názvy okien ani obsah, iba názvy aplikácií, v ktorých gestá začali.",
        start: "Zaznamenať diagnostiku",
        recordingFormat: "Nahráva sa: skúste teraz svoje gestá (%d s)",
        finishNow: "Dokončiť teraz",
        copied: "Správa skopírovaná. Vložte ju do správy pre toho, kto vám pomáha.",
        copyAgain: "Kopírovať znova"
    )

    static let de = ForkTrackpadRecordingStrings(
        title: "Gesten-Diagnose",
        caption: "Zeichnet 30 Sekunden lang auf, was die Gesten empfangen, während du sie ausprobierst, und kopiert dann einen Bericht für die Person, die dir hilft. Er enthält keinen getippten Text, keine Fenstertitel und keine Inhalte, nur die Namen der Apps, in denen Gesten begannen.",
        start: "Diagnose aufzeichnen",
        recordingFormat: "Aufnahme: probiere jetzt deine Gesten aus (%d s)",
        finishNow: "Jetzt beenden",
        copied: "Bericht kopiert. Füge ihn in eine Nachricht an die Person ein, die dir hilft.",
        copyAgain: "Erneut kopieren"
    )

    static let fr = ForkTrackpadRecordingStrings(
        title: "Diagnostic des gestes",
        caption: "Enregistre pendant 30 secondes ce que reçoivent les gestes pendant que tu les essaies, puis copie un rapport à envoyer à la personne qui t'aide. Il ne contient ni texte tapé, ni titre de fenêtre, ni contenu, seulement le nom des apps où les gestes ont commencé.",
        start: "Enregistrer un diagnostic",
        recordingFormat: "Enregistrement : fais tes gestes maintenant (%d s)",
        finishNow: "Terminer maintenant",
        copied: "Rapport copié. Colle-le dans un message à la personne qui t'aide.",
        copyAgain: "Copier à nouveau"
    )

    static let it = ForkTrackpadRecordingStrings(
        title: "Diagnostica dei gesti",
        caption: "Registra per 30 secondi ciò che ricevono i gesti mentre li provi, poi copia un rapporto da inviare a chi ti aiuta. Non contiene testo digitato, titoli di finestre né contenuti, solo i nomi delle app in cui sono iniziati i gesti.",
        start: "Registra una diagnostica",
        recordingFormat: "Registrazione: prova ora i tuoi gesti (%d s)",
        finishNow: "Termina ora",
        copied: "Rapporto copiato. Incollalo in un messaggio a chi ti aiuta.",
        copyAgain: "Copia di nuovo"
    )

    static let ja = ForkTrackpadRecordingStrings(
        title: "ジェスチャ診断",
        caption: "ジェスチャを試している間の 30 秒間、ジェスチャが受け取る内容を記録し、手伝ってくれる人に送るレポートをコピーします。入力した文字、ウインドウのタイトル、内容は含まれず、ジェスチャを始めたアプリの名前だけが含まれます。",
        start: "診断を記録",
        recordingFormat: "記録中：今ジェスチャを試してください（%d 秒）",
        finishNow: "今すぐ終了",
        copied: "レポートをコピーしました。手伝ってくれる人へのメッセージに貼り付けてください。",
        copyAgain: "もう一度コピー"
    )

    static let ko = ForkTrackpadRecordingStrings(
        title: "제스처 진단",
        caption: "제스처를 시도하는 30초 동안 제스처가 받는 내용을 기록한 다음, 도와주는 사람에게 보낼 보고서를 복사합니다. 입력한 텍스트, 윈도우 제목, 내용은 포함되지 않으며, 제스처를 시작한 앱의 이름만 포함됩니다.",
        start: "진단 기록",
        recordingFormat: "기록 중: 지금 제스처를 시도하세요 (%d초)",
        finishNow: "지금 끝내기",
        copied: "보고서를 복사했습니다. 도와주는 사람에게 보낼 메시지에 붙여 넣으세요.",
        copyAgain: "다시 복사"
    )

    static let uk = ForkTrackpadRecordingStrings(
        title: "Діагностика жестів",
        caption: "Протягом 30 секунд записує, що отримують жести, поки ви їх пробуєте, потім копіює звіт, щоб надіслати тому, хто вам допомагає. У ньому немає набраного тексту, заголовків вікон і вмісту, лише назви програм, де починалися жести.",
        start: "Записати діагностику",
        recordingFormat: "Запис: спробуйте жести зараз (%d с)",
        finishNow: "Завершити зараз",
        copied: "Звіт скопійовано. Вставте його в повідомлення тому, хто вам допомагає.",
        copyAgain: "Скопіювати знову"
    )

    static let zhHans = ForkTrackpadRecordingStrings(
        title: "手势诊断",
        caption: "在你尝试手势的 30 秒内记录手势收到的内容，然后复制一份报告，发给帮助你的人。报告不包含输入的文字、窗口标题或内容，只包含手势开始时所在 App 的名称。",
        start: "记录诊断",
        recordingFormat: "正在记录：现在试试你的手势（%d 秒）",
        finishNow: "立即结束",
        copied: "报告已复制。把它粘贴到发给帮助你的人的消息里。",
        copyAgain: "再次复制"
    )

    static let zhTW = ForkTrackpadRecordingStrings(
        title: "手勢診斷",
        caption: "在你嘗試手勢的 30 秒內記錄手勢收到的內容，然後拷貝一份報告，傳給幫助你的人。報告不包含輸入的文字、視窗標題或內容，只包含手勢開始時所在 App 的名稱。",
        start: "記錄診斷",
        recordingFormat: "正在記錄：現在試試你的手勢（%d 秒）",
        finishNow: "立即結束",
        copied: "報告已拷貝。把它貼到傳給幫助你的人的訊息裡。",
        copyAgain: "再次拷貝"
    )

    static let zhHK = ForkTrackpadRecordingStrings(
        title: "手勢診斷",
        caption: "在你嘗試手勢的 30 秒內記錄手勢收到的內容，然後拷貝一份報告，傳給幫助你的人。報告不包含輸入的文字、視窗標題或內容，只包含手勢開始時所在 App 的名稱。",
        start: "記錄診斷",
        recordingFormat: "正在記錄：現在試試你的手勢（%d 秒）",
        finishNow: "立即結束",
        copied: "報告已拷貝。把它貼到傳給幫助你的人的訊息裡。",
        copyAgain: "再次拷貝"
    )
}
