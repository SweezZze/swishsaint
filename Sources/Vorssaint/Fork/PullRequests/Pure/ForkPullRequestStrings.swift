// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

/// The pull requests' words: their card and their settings page. Same
/// contract as the other fork strings: memberwise init in declaration order,
/// one static per language. `%@` takes a time, a duration, « 3/4 » or a
/// check's name.
struct ForkPullRequestStrings {
    let featureTitle: String
    let summary: String
    let cardTitle: String
    let loading: String
    let empty: String
    let unreachable: String
    let offline: String
    let waiting: String
    let noChecks: String
    let tests: String
    let remaining: String
    let failed: String
    let noMachine: String
    let conflict: String
    let draft: String
    let ready: String
    let publishQueued: String
    let publishing: String
    let publishFailed: String
    let merged: String
    let published: String
    let openHint: String
    let whereToLook: String
    let openIslandSettings: String
    let scopeTitle: String
    let scopeMine: String
    let scopeTeam: String
    let accountTitle: String
    let accountBody: String

    static func strings(_ language: AppLanguage) -> ForkPullRequestStrings {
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

    func offlineSince(_ time: String) -> String { String(format: offline, time) }

    /// Where a pull request stands, with the time left when it can be known
    /// and the time spent waiting when it cannot.
    func status(_ stage: ForkPullRequestItem.Stage, now: Date, locale: Locale) -> String {
        func since(_ text: String, _ date: Date?) -> String {
            guard let date else { return text }
            return text + " · " + ForkPullRequestRules.duration(now.timeIntervalSince(date), locale: locale)
        }
        func until(_ text: String, _ eta: Date?) -> String {
            guard let left = ForkPullRequestRules.remaining(eta, now: now, locale: locale) else { return text }
            return text + " · " + String(format: remaining, left)
        }
        switch stage {
        case .waiting(let date): return since(waiting, date)
        case .noChecks: return noChecks
        case .testing(let done, let total, let eta): return until(String(format: tests, "\(done)/\(total)"), eta)
        case .failed(let check): return String(format: failed, check)
        case .noMachine: return noMachine
        case .conflict: return conflict
        case .draft: return draft
        case .ready: return ready
        case .publishQueued(let date): return since(publishQueued, date)
        case .publishing(let eta): return until(publishing, eta)
        case .publishFailed: return publishFailed
        case .merged: return merged
        case .published: return published
        }
    }
}

extension ForkPullRequestStrings {
    static let enUS = ForkPullRequestStrings(
        featureTitle: "Pull Requests",
        summary: "Shows where the app’s pull requests stand on GitHub, under your Claude usage in the island.",
        cardTitle: "Pull requests",
        loading: "Reading GitHub…",
        empty: "No pull request in progress",
        unreachable: "GitHub can’t be reached",
        offline: "Offline, as of %@",
        waiting: "Waiting for GitHub",
        noChecks: "No test started",
        tests: "Tests %@",
        remaining: "%@ left",
        failed: "Failed: %@",
        noMachine: "No machine at GitHub, run again",
        conflict: "Conflict to resolve",
        draft: "Draft, tests passed",
        ready: "Ready to merge",
        publishQueued: "Release waiting",
        publishing: "Releasing",
        publishFailed: "Release failed",
        merged: "Merged, in the next update",
        published: "Update available",
        openHint: "Opens it on GitHub",
        whereToLook: "Open the island and go to the AI page: the pull requests are under the usage cards. GitHub is only asked while that page is open.",
        openIslandSettings: "AI page settings…",
        scopeTitle: "Show",
        scopeMine: "My pull requests",
        scopeTeam: "The whole team’s",
        accountTitle: "GitHub account",
        accountBody: "Uses the account signed in to the gh command on this Mac, only to read. Without it, everyone’s pull requests are shown and refresh every 10 minutes.")

    static let ptBR = ForkPullRequestStrings(
        featureTitle: "Pull requests",
        summary: "Mostra o andamento dos pull requests do app no GitHub, abaixo do seu uso do Claude na ilha.",
        cardTitle: "Pull requests",
        loading: "Lendo o GitHub…",
        empty: "Nenhum pull request em andamento",
        unreachable: "Não foi possível acessar o GitHub",
        offline: "Offline, dados de %@",
        waiting: "Aguardando o GitHub",
        noChecks: "Nenhum teste iniciado",
        tests: "Testes %@",
        remaining: "faltam %@",
        failed: "Falhou: %@",
        noMachine: "Sem máquina no GitHub, execute de novo",
        conflict: "Conflito a resolver",
        draft: "Rascunho, testes aprovados",
        ready: "Pronto para o merge",
        publishQueued: "Publicação na fila",
        publishing: "Publicando",
        publishFailed: "Falha na publicação",
        merged: "Integrado, na próxima atualização",
        published: "Atualização disponível",
        openHint: "Abre no GitHub",
        whereToLook: "Abra a ilha e vá até a página de IA: os pull requests ficam abaixo dos cartões de uso. O GitHub só é consultado enquanto essa página está aberta.",
        openIslandSettings: "Ajustes da página de IA…",
        scopeTitle: "Mostrar",
        scopeMine: "Meus pull requests",
        scopeTeam: "Os de toda a equipe",
        accountTitle: "Conta do GitHub",
        accountBody: "Usa a conta conectada ao comando gh neste Mac, somente para leitura. Sem ela, os pull requests de todos aparecem e são atualizados a cada 10 minutos.")

    static let tr = ForkPullRequestStrings(
        featureTitle: "Pull request’ler",
        summary: "Uygulamanın GitHub’daki pull request’lerinin durumunu adada Claude kullanımının altında gösterir.",
        cardTitle: "Pull request’ler",
        loading: "GitHub okunuyor…",
        empty: "Süren pull request yok",
        unreachable: "GitHub’a ulaşılamıyor",
        offline: "Çevrimdışı, %@ itibarıyla",
        waiting: "GitHub bekleniyor",
        noChecks: "Başlatılan test yok",
        tests: "Testler %@",
        remaining: "%@ kaldı",
        failed: "Başarısız: %@",
        noMachine: "GitHub’da makine yok, yeniden çalıştır",
        conflict: "Çözülecek çakışma var",
        draft: "Taslak, testler geçti",
        ready: "Birleştirmeye hazır",
        publishQueued: "Yayın sırada",
        publishing: "Yayınlanıyor",
        publishFailed: "Yayın başarısız",
        merged: "Birleştirildi, sonraki güncellemede",
        published: "Güncelleme hazır",
        openHint: "GitHub’da açar",
        whereToLook: "Adayı aç ve yapay zekâ sayfasına git: pull request’ler kullanım kartlarının altındadır. GitHub’a yalnızca o sayfa açıkken sorulur.",
        openIslandSettings: "Yapay zekâ sayfası ayarları…",
        scopeTitle: "Göster",
        scopeMine: "Benim pull request’lerim",
        scopeTeam: "Tüm ekibinkiler",
        accountTitle: "GitHub hesabı",
        accountBody: "Bu Mac’te gh komutuna giriş yapılmış hesabı yalnızca okumak için kullanır. Hesap yoksa herkesin pull request’leri gösterilir ve 10 dakikada bir yenilenir.")

    static let ru = ForkPullRequestStrings(
        featureTitle: "Pull requests",
        summary: "Показывает состояние pull requests приложения на GitHub под расходом Claude в островке.",
        cardTitle: "Pull requests",
        loading: "Чтение GitHub…",
        empty: "Нет активных pull requests",
        unreachable: "GitHub недоступен",
        offline: "Не в сети, данные на %@",
        waiting: "Ожидание GitHub",
        noChecks: "Тесты не запускались",
        tests: "Тесты %@",
        remaining: "осталось %@",
        failed: "Ошибка: %@",
        noMachine: "У GitHub нет машины, запустите снова",
        conflict: "Нужно решить конфликт",
        draft: "Черновик, тесты пройдены",
        ready: "Готов к слиянию",
        publishQueued: "Публикация в очереди",
        publishing: "Публикация",
        publishFailed: "Публикация не удалась",
        merged: "Слит, будет в следующем обновлении",
        published: "Доступно обновление",
        openHint: "Открывает на GitHub",
        whereToLook: "Откройте островок и перейдите на страницу ИИ: pull requests находятся под карточками расхода. GitHub опрашивается, только пока эта страница открыта.",
        openIslandSettings: "Настройки страницы ИИ…",
        scopeTitle: "Показывать",
        scopeMine: "Мои pull requests",
        scopeTeam: "Всей команды",
        accountTitle: "Аккаунт GitHub",
        accountBody: "Использует аккаунт, с которым выполнен вход в команду gh на этом Mac, только для чтения. Без него показаны pull requests всех участников, обновление раз в 10 минут.")

    static let es = ForkPullRequestStrings(
        featureTitle: "Pull requests",
        summary: "Muestra cómo van las pull requests de la app en GitHub, debajo de tu uso de Claude en la isla.",
        cardTitle: "Pull requests",
        loading: "Leyendo GitHub…",
        empty: "Ninguna pull request en curso",
        unreachable: "No se puede acceder a GitHub",
        offline: "Sin conexión, datos de las %@",
        waiting: "Esperando a GitHub",
        noChecks: "Ninguna prueba iniciada",
        tests: "Pruebas %@",
        remaining: "quedan %@",
        failed: "Falló: %@",
        noMachine: "GitHub sin máquina, vuelve a ejecutar",
        conflict: "Conflicto por resolver",
        draft: "Borrador, pruebas superadas",
        ready: "Lista para fusionar",
        publishQueued: "Publicación en espera",
        publishing: "Publicando",
        publishFailed: "Falló la publicación",
        merged: "Fusionada, en la próxima actualización",
        published: "Actualización disponible",
        openHint: "La abre en GitHub",
        whereToLook: "Abre la isla y ve a la página de IA: las pull requests están debajo de las tarjetas de uso. Solo se consulta GitHub mientras esa página está abierta.",
        openIslandSettings: "Ajustes de la página de IA…",
        scopeTitle: "Mostrar",
        scopeMine: "Mis pull requests",
        scopeTeam: "Las de todo el equipo",
        accountTitle: "Cuenta de GitHub",
        accountBody: "Usa la cuenta con la que iniciaste sesión en el comando gh en este Mac, solo para leer. Sin ella se muestran las pull requests de todos y se actualizan cada 10 minutos.")

    static let sk = ForkPullRequestStrings(
        featureTitle: "Pull requesty",
        summary: "Ukazuje stav pull requestov aplikácie na GitHube pod tvojou spotrebou Claude v ostrove.",
        cardTitle: "Pull requesty",
        loading: "Načítava sa GitHub…",
        empty: "Žiadny prebiehajúci pull request",
        unreachable: "GitHub je nedostupný",
        offline: "Offline, stav z %@",
        waiting: "Čaká sa na GitHub",
        noChecks: "Žiadny test nespustený",
        tests: "Testy %@",
        remaining: "zostáva %@",
        failed: "Zlyhalo: %@",
        noMachine: "GitHub nemá stroj, spusti znova",
        conflict: "Treba vyriešiť konflikt",
        draft: "Koncept, testy prešli",
        ready: "Pripravený na zlúčenie",
        publishQueued: "Vydanie čaká",
        publishing: "Vydáva sa",
        publishFailed: "Vydanie zlyhalo",
        merged: "Zlúčený, v ďalšej aktualizácii",
        published: "Aktualizácia je k dispozícii",
        openHint: "Otvorí ho na GitHube",
        whereToLook: "Otvor ostrov a prejdi na stránku AI: pull requesty sú pod kartami spotreby. GitHub sa pýta, len kým je táto stránka otvorená.",
        openIslandSettings: "Nastavenia stránky AI…",
        scopeTitle: "Zobraziť",
        scopeMine: "Moje pull requesty",
        scopeTeam: "Celého tímu",
        accountTitle: "Účet GitHub",
        accountBody: "Používa účet prihlásený v príkaze gh na tomto Macu, iba na čítanie. Bez neho sa zobrazia pull requesty všetkých a obnovujú sa každých 10 minút.")

    static let de = ForkPullRequestStrings(
        featureTitle: "Pull Requests",
        summary: "Zeigt den Stand der Pull Requests der App auf GitHub, unter deiner Claude-Nutzung in der Insel.",
        cardTitle: "Pull Requests",
        loading: "GitHub wird gelesen…",
        empty: "Kein Pull Request in Arbeit",
        unreachable: "GitHub ist nicht erreichbar",
        offline: "Offline, Stand %@",
        waiting: "Warten auf GitHub",
        noChecks: "Kein Test gestartet",
        tests: "Tests %@",
        remaining: "noch %@",
        failed: "Fehlgeschlagen: %@",
        noMachine: "Keine Maschine bei GitHub, neu starten",
        conflict: "Konflikt zu lösen",
        draft: "Entwurf, Tests bestanden",
        ready: "Bereit zum Mergen",
        publishQueued: "Veröffentlichung wartet",
        publishing: "Wird veröffentlicht",
        publishFailed: "Veröffentlichung fehlgeschlagen",
        merged: "Gemergt, im nächsten Update",
        published: "Update verfügbar",
        openHint: "Öffnet ihn auf GitHub",
        whereToLook: "Öffne die Insel und geh zur KI-Seite: Die Pull Requests stehen unter den Nutzungskarten. GitHub wird nur abgefragt, solange diese Seite offen ist.",
        openIslandSettings: "Einstellungen der KI-Seite…",
        scopeTitle: "Anzeigen",
        scopeMine: "Meine Pull Requests",
        scopeTeam: "Die des ganzen Teams",
        accountTitle: "GitHub-Account",
        accountBody: "Nutzt den Account, der auf diesem Mac beim Befehl gh angemeldet ist, nur zum Lesen. Ohne ihn erscheinen die Pull Requests aller und werden alle 10 Minuten aktualisiert.")

    static let fr = ForkPullRequestStrings(
        featureTitle: "Pull requests",
        summary: "Montre où en sont les pull requests de l’app sur GitHub, sous ta consommation Claude dans l’île.",
        cardTitle: "Pull requests",
        loading: "Lecture de GitHub…",
        empty: "Aucune pull request en cours",
        unreachable: "GitHub est injoignable",
        offline: "Hors ligne, état de %@",
        waiting: "En attente chez GitHub",
        noChecks: "Aucun test lancé",
        tests: "Tests %@",
        remaining: "encore %@",
        failed: "Échec\u{00A0}: %@",
        noMachine: "Pas de machine chez GitHub, à relancer",
        conflict: "Conflit à résoudre",
        draft: "Brouillon, tests réussis",
        ready: "Prête à fusionner",
        publishQueued: "Publication en attente",
        publishing: "Publication",
        publishFailed: "Échec de la publication",
        merged: "Fusionnée, dans la prochaine mise à jour",
        published: "Mise à jour disponible",
        openHint: "L’ouvre sur GitHub",
        whereToLook: "Ouvre l’île et va sur la page IA\u{00A0}: les pull requests sont sous les cartes de consommation. GitHub n’est interrogé que pendant que cette page est ouverte.",
        openIslandSettings: "Réglages de la page IA…",
        scopeTitle: "Afficher",
        scopeMine: "Mes pull requests",
        scopeTeam: "Celles de toute l’équipe",
        accountTitle: "Compte GitHub",
        accountBody: "Utilise le compte connecté à la commande gh sur ce Mac, en lecture seule. Sans lui, les pull requests de tout le monde s’affichent, actualisées toutes les 10 minutes.")

    static let it = ForkPullRequestStrings(
        featureTitle: "Pull request",
        summary: "Mostra a che punto sono le pull request dell’app su GitHub, sotto il tuo consumo di Claude nell’isola.",
        cardTitle: "Pull request",
        loading: "Lettura di GitHub…",
        empty: "Nessuna pull request in corso",
        unreachable: "GitHub non è raggiungibile",
        offline: "Offline, dati delle %@",
        waiting: "In attesa di GitHub",
        noChecks: "Nessun test avviato",
        tests: "Test %@",
        remaining: "ancora %@",
        failed: "Non riuscito: %@",
        noMachine: "Nessuna macchina su GitHub, riavvia",
        conflict: "Conflitto da risolvere",
        draft: "Bozza, test superati",
        ready: "Pronta per il merge",
        publishQueued: "Pubblicazione in attesa",
        publishing: "Pubblicazione",
        publishFailed: "Pubblicazione non riuscita",
        merged: "Unita, nel prossimo aggiornamento",
        published: "Aggiornamento disponibile",
        openHint: "La apre su GitHub",
        whereToLook: "Apri l’isola e vai alla pagina IA: le pull request sono sotto le schede del consumo. GitHub viene interrogato solo mentre quella pagina è aperta.",
        openIslandSettings: "Impostazioni della pagina IA…",
        scopeTitle: "Mostra",
        scopeMine: "Le mie pull request",
        scopeTeam: "Quelle di tutto il team",
        accountTitle: "Account GitHub",
        accountBody: "Usa l’account con cui hai effettuato l’accesso al comando gh su questo Mac, in sola lettura. Senza, compaiono le pull request di tutti, aggiornate ogni 10 minuti.")

    static let ja = ForkPullRequestStrings(
        featureTitle: "プルリクエスト",
        summary: "アプリのプルリクエストのGitHubでの状況を、アイランドのClaude使用量の下に表示します。",
        cardTitle: "プルリクエスト",
        loading: "GitHubを読み込み中…",
        empty: "進行中のプルリクエストはありません",
        unreachable: "GitHubに接続できません",
        offline: "オフライン、%@時点",
        waiting: "GitHubの空き待ち",
        noChecks: "テスト未実行",
        tests: "テスト %@",
        remaining: "残り%@",
        failed: "失敗: %@",
        noMachine: "GitHubに空きなし、再実行が必要",
        conflict: "コンフリクトの解消が必要",
        draft: "下書き、テスト合格",
        ready: "マージ可能",
        publishQueued: "公開待ち",
        publishing: "公開中",
        publishFailed: "公開に失敗",
        merged: "マージ済み、次のアップデートで公開",
        published: "アップデートあり",
        openHint: "GitHubで開きます",
        whereToLook: "アイランドを開いてAIページに移動すると、使用量カードの下にプルリクエストがあります。GitHubに問い合わせるのは、このページを開いている間だけです。",
        openIslandSettings: "AIページの設定…",
        scopeTitle: "表示",
        scopeMine: "自分のプルリクエスト",
        scopeTeam: "チーム全員",
        accountTitle: "GitHubアカウント",
        accountBody: "このMacのghコマンドでサインインしているアカウントを、読み取りだけに使います。ない場合は全員のプルリクエストを表示し、10分ごとに更新します。")

    static let ko = ForkPullRequestStrings(
        featureTitle: "풀 리퀘스트",
        summary: "앱의 풀 리퀘스트가 GitHub에서 어떤 상태인지 아일랜드의 Claude 사용량 아래에 보여줍니다.",
        cardTitle: "풀 리퀘스트",
        loading: "GitHub 읽는 중…",
        empty: "진행 중인 풀 리퀘스트 없음",
        unreachable: "GitHub에 연결할 수 없음",
        offline: "오프라인, %@ 기준",
        waiting: "GitHub 대기 중",
        noChecks: "실행된 테스트 없음",
        tests: "테스트 %@",
        remaining: "%@ 남음",
        failed: "실패: %@",
        noMachine: "GitHub에 머신 없음, 다시 실행 필요",
        conflict: "충돌 해결 필요",
        draft: "초안, 테스트 통과",
        ready: "병합 준비됨",
        publishQueued: "게시 대기 중",
        publishing: "게시 중",
        publishFailed: "게시 실패",
        merged: "병합됨, 다음 업데이트에 포함",
        published: "업데이트 있음",
        openHint: "GitHub에서 엽니다",
        whereToLook: "아일랜드를 열고 AI 페이지로 이동하면 사용량 카드 아래에 풀 리퀘스트가 있습니다. 이 페이지가 열려 있을 때만 GitHub에 요청합니다.",
        openIslandSettings: "AI 페이지 설정…",
        scopeTitle: "표시",
        scopeMine: "내 풀 리퀘스트",
        scopeTeam: "팀 전체",
        accountTitle: "GitHub 계정",
        accountBody: "이 Mac의 gh 명령에 로그인된 계정을 읽기 용도로만 사용합니다. 계정이 없으면 모두의 풀 리퀘스트를 표시하고 10분마다 새로 고칩니다.")

    static let uk = ForkPullRequestStrings(
        featureTitle: "Pull requests",
        summary: "Показує стан pull requests програми на GitHub під витратами Claude в острівці.",
        cardTitle: "Pull requests",
        loading: "Читання GitHub…",
        empty: "Немає активних pull requests",
        unreachable: "GitHub недоступний",
        offline: "Не в мережі, дані на %@",
        waiting: "Очікування GitHub",
        noChecks: "Тести не запускалися",
        tests: "Тести %@",
        remaining: "лишилося %@",
        failed: "Помилка: %@",
        noMachine: "GitHub не має машини, запустіть знову",
        conflict: "Потрібно розв’язати конфлікт",
        draft: "Чернетка, тести пройдено",
        ready: "Готовий до злиття",
        publishQueued: "Публікація в черзі",
        publishing: "Публікація",
        publishFailed: "Не вдалося опублікувати",
        merged: "Злито, буде в наступному оновленні",
        published: "Доступне оновлення",
        openHint: "Відкриває на GitHub",
        whereToLook: "Відкрийте острівець і перейдіть на сторінку ШІ: pull requests розташовані під картками витрат. GitHub опитується, лише поки ця сторінка відкрита.",
        openIslandSettings: "Налаштування сторінки ШІ…",
        scopeTitle: "Показувати",
        scopeMine: "Мої pull requests",
        scopeTeam: "Усієї команди",
        accountTitle: "Обліковий запис GitHub",
        accountBody: "Використовує обліковий запис, з яким виконано вхід у команду gh на цьому Mac, лише для читання. Без нього показано pull requests усіх учасників з оновленням кожні 10 хвилин.")

    static let zhHans = ForkPullRequestStrings(
        featureTitle: "拉取请求",
        summary: "在灵动岛的 Claude 用量下方显示本应用的拉取请求在 GitHub 上的进度。",
        cardTitle: "拉取请求",
        loading: "正在读取 GitHub…",
        empty: "没有进行中的拉取请求",
        unreachable: "无法连接 GitHub",
        offline: "离线，截至 %@",
        waiting: "等待 GitHub",
        noChecks: "未运行测试",
        tests: "测试 %@",
        remaining: "剩余 %@",
        failed: "失败：%@",
        noMachine: "GitHub 没有可用机器，请重新运行",
        conflict: "有冲突待解决",
        draft: "草稿，测试已通过",
        ready: "可以合并",
        publishQueued: "等待发布",
        publishing: "正在发布",
        publishFailed: "发布失败",
        merged: "已合并，将随下次更新发布",
        published: "有可用更新",
        openHint: "在 GitHub 上打开",
        whereToLook: "打开灵动岛并前往 AI 页面：拉取请求位于用量卡片下方。只有该页面打开时才会查询 GitHub。",
        openIslandSettings: "AI 页面设置…",
        scopeTitle: "显示",
        scopeMine: "我的拉取请求",
        scopeTeam: "整个团队的",
        accountTitle: "GitHub 账户",
        accountBody: "使用这台 Mac 上 gh 命令已登录的账户，仅用于读取。没有账户时显示所有人的拉取请求，每 10 分钟刷新一次。")

    static let zhTW = ForkPullRequestStrings(
        featureTitle: "拉取請求",
        summary: "在動態島的 Claude 用量下方顯示本 App 的拉取請求在 GitHub 上的進度。",
        cardTitle: "拉取請求",
        loading: "正在讀取 GitHub…",
        empty: "沒有進行中的拉取請求",
        unreachable: "無法連線至 GitHub",
        offline: "離線，截至 %@",
        waiting: "等待 GitHub",
        noChecks: "未執行測試",
        tests: "測試 %@",
        remaining: "剩餘 %@",
        failed: "失敗：%@",
        noMachine: "GitHub 沒有可用機器，請重新執行",
        conflict: "有衝突待解決",
        draft: "草稿，測試已通過",
        ready: "可以合併",
        publishQueued: "等待發布",
        publishing: "正在發布",
        publishFailed: "發布失敗",
        merged: "已合併，將隨下次更新發布",
        published: "有可用更新",
        openHint: "在 GitHub 上打開",
        whereToLook: "打開動態島並前往 AI 頁面：拉取請求位於用量卡片下方。只有該頁面打開時才會查詢 GitHub。",
        openIslandSettings: "AI 頁面設定…",
        scopeTitle: "顯示",
        scopeMine: "我的拉取請求",
        scopeTeam: "整個團隊的",
        accountTitle: "GitHub 帳號",
        accountBody: "使用這台 Mac 上 gh 指令已登入的帳號，僅用於讀取。沒有帳號時顯示所有人的拉取請求，每 10 分鐘重新整理一次。")

    static let zhHK = ForkPullRequestStrings(
        featureTitle: "拉取請求",
        summary: "在動態島的 Claude 用量下方顯示本 App 的拉取請求在 GitHub 上的進度。",
        cardTitle: "拉取請求",
        loading: "正在讀取 GitHub…",
        empty: "沒有進行中的拉取請求",
        unreachable: "無法連接 GitHub",
        offline: "離線，截至 %@",
        waiting: "等待 GitHub",
        noChecks: "未執行測試",
        tests: "測試 %@",
        remaining: "剩餘 %@",
        failed: "失敗：%@",
        noMachine: "GitHub 沒有可用機器，請重新執行",
        conflict: "有衝突待解決",
        draft: "草稿，測試已通過",
        ready: "可以合併",
        publishQueued: "等待發佈",
        publishing: "正在發佈",
        publishFailed: "發佈失敗",
        merged: "已合併，將隨下次更新發佈",
        published: "有可用更新",
        openHint: "在 GitHub 上開啟",
        whereToLook: "開啟動態島並前往 AI 頁面：拉取請求位於用量卡片下方。只有該頁面開啟時才會查詢 GitHub。",
        openIslandSettings: "AI 頁面設定…",
        scopeTitle: "顯示",
        scopeMine: "我的拉取請求",
        scopeTeam: "整個團隊的",
        accountTitle: "GitHub 帳戶",
        accountBody: "使用這部 Mac 上 gh 指令已登入的帳戶，僅用於讀取。沒有帳戶時顯示所有人的拉取請求，每 10 分鐘重新整理一次。")
}
