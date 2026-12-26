# TouchPictureBook 共通開発ルール

Claude Code と Codex が共通で参照する、開発ルールの正本です。
経緯、仕様、決定、進捗、不具合は引き継ぎの起点である [PROJECT_HANDOVER.md](PROJECT_HANDOVER.md)、ホーム画面の仕様は [docs/HOME_SCREEN_SPEC.md](docs/HOME_SCREEN_SPEC.md)、おやすみのうたの仕様は [docs/BEDTIME_SCREEN_SPEC.md](docs/BEDTIME_SCREEN_SPEC.md) に書きます。

## 0. この文書の読み方

各項目の根拠を次の印で区別します。

| 印 | 意味 |
| --- | --- |
| 【現状】 | 2026-12-25 時点のコード・設定から読み取った事実。設計意図まで確認したものではない |
| 【決定】 | よしとさんが指示した内容(日付の記載がないものは 2026-12-25) |
| 【提案】 | 今回の整備で AI が提案した内容。よしとさんの承認前であり、確定ルールではない |

- 2026-12-25 の整備以前、リポジトリの現行ファイルと Git 履歴のどちらにも、AGENTS.md、CLAUDE.md、README.md、設計文書はなかった。
- 文書とコードが食い違うときは、どちらが正しいか決めつけず、差異を報告して PROJECT_HANDOVER.md に記録する。

## 1. プロジェクト概要

- 【現状】幼児向けのタッチ絵本 iPhone アプリ。画面上のタイトルは「さわって えほん」。
- 【現状】機能は、しかけ絵本、動画ライブラリ、どうぶつタッチ、おやすみのうた、設定(動画画面の外観)。おはなし絵本は未実装で、ホームにも表示しない(定義と画像は残す)。

## 2. 技術スタック

【現状】

- Swift(`SWIFT_VERSION = 5.0`)、SwiftUI、SpriteKit、AVFoundation、Observation。必要な箇所で UIKit を併用
- `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`。注釈のない型は MainActor に隔離される
- iOS Deployment Target 27.0、iPhone のみ(`TARGETED_DEVICE_FAMILY = 1`)
- Bundle Identifier `com.yoshito.touchpicturebook`、自動署名
- 外部ライブラリとテストターゲットはない

## 3. アーキテクチャ

【現状】

- エントリは `TouchPictureBookApp`。起動時に `SoundManager.shared` を初期化し、`HomeView` を表示する
- 画面は機能ごとの SwiftUI View。状態は主に `@State`、動画機能は `@Observable` クラス(`VideoPlayerManager`、`VideoPlaylistStore`)で管理する
- アプリ全体で1つの資源は `static let shared` で持つ(`SoundManager`、`VideoOrientationController`、`HomeBackgroundPlayer`、`BedtimeAudioManager`、`BedtimeBackgroundPlayer`)

## 4. フォルダ構成

【現状】Git のルートは `Untitled Project/`。この文書もそこにある。

```
Untitled Project/
├── PROJECT_HANDOVER.md / PROJECT_RULES.md / AGENTS.md / CLAUDE.md
├── docs/
├── TouchPictureBook-Info.plist  バックグラウンド音声の設定だけ。残りはXcodeが生成
├── TouchPictureBook.xcodeproj
└── TouchPictureBook/            アプリ本体(Xcode の同期フォルダ)
    ├── App/                     起動、外観(ライト/ダーク)
    ├── Core/Managers/           SoundManager
    ├── Core/Models/             BookType(ホームの項目)
    ├── Features/Home/           ホーム、背景動画、設定
    ├── Features/InteractiveBook/Book1_Interactive/Screen101〜105
    ├── Features/Video/          動画ライブラリ、再生、プレイリスト
    ├── Features/AnimalTouch/    どうぶつタッチ
    ├── Features/Bedtime/        おやすみのうた
    ├── Shared/                  共通部品、ページめくり
    ├── ILower/                  Assets.xcassets、Sounds
    ├── mover/                   動画ライブラリ用 MP4
    ├── ホーム画面/              ホーム画面用 MP4・PNG
    └── おやすみ/                おやすみのうた用 MP3・PNG・MP4
```

- `TouchPictureBook/` は同期フォルダ(`PBXFileSystemSynchronizedRootGroup`)。中に置いたファイルは pbxproj を編集しなくてもターゲットに入る
- 同梱リソースはアプリバンドルの直下に平らに並び、`mover` や `Sounds` のフォルダ階層は残らない。別フォルダでも同名ファイルは衝突する
- しかけ絵本の画面は `Screen` + 3桁番号で命名する

## 5. SwiftUI・SpriteKit の実装規約

【現状】

- レイアウトは `GeometryReader` と画面比率または画像座標からの換算で行う
- 全画面背景はアスペクト比を保って画面を埋め、はみ出しを切り取る
- `SKScene` は `scaleMode = .resizeFill`。`SpriteView` の View が `@State` で保持する
- スプライトシートは4列×2行の8コマ
- しかけ絵本の各ゲームは `isActive` を受け取り、非表示時とページめくり中は処理と効果音を止める

【提案】

- 新しい SwiftUI View も既存と同じく機能フォルダに置き、ファイル内だけで使う型は `private` にする

## 6. 共通 UI・画面遷移

【現状】

- ホームは `NavigationStack` と `navigationDestination(isPresented:)` で遷移する

| ホームの項目 | `BookType` | 遷移先 |
| --- | --- | --- |
| しかけえほん | `.interactive` | `InteractiveBookView` |
| どうがをみる | `.pointing` | `VideoHomeView` |
| どうぶつタッチ | `.learning` | `AnimalTouchGameView` |
| おやすみのうた | `.bedtime` | `BedtimeView` |
| (非表示)おはなしえほん | `.story` | なし(未実装) |
| 歯車 | なし | `SettingsView` |

- `BookType` の `.pointing` と `.learning` は旧項目名の名残で、表示内容と一致しない
- しかけ絵本のページ送りは `InteractiveBookView.implementedPages`(実装済みの5ページ)を循環する。5ページ目の「次へ」は1ページ目、1ページ目の「前へ」は5ページ目へ移る。ページの追加時はこの一覧と `BookPageContent` を更新する。設計上の総数8は `plannedPageCount` に残す。前へ/ホーム/次へは `BookNavigationBar`、ページめくりは `PageTurnTransition`(0.7秒)
- どうぶつタッチと動画ライブラリからホームへ戻る操作は、チャイルドロック(11章)に従う。しかけ絵本のホームボタンと、おやすみのうたの戻るボタンは確認なしで戻る
- 画面は縦固定。横向きは動画の全画面表示中だけ `VideoOrientationController` と AppDelegate が許可する
- 外観設定は `appAppearance` に保存し、`storedAppearance()` を付けた動画系画面と設定画面に反映する。ホームは常にライト表示

## 7. 音声再生

【現状】

- BGM と画面共通の効果音は `SoundManager.shared` が管理する。どうぶつタッチの鳴き声だけは `AnimalTouchScene` が自分の `AVAudioPlayer` で、おやすみ音源は `BedtimeAudioManager` が再生する
- 音量はホームBGM 0.30、その他のBGM 0.25、効果音 0.8。鳴き声には音量指定がない
- オーディオセッションは通常 `.ambient`、動画とおやすみ音源の再生時 `.playback`。停止時に通常へ戻す。切り替えは `SoundManager` だけが行う
- BGM は画面の表示中だけ再生し、アプリが非アクティブになったら一時停止、画面を離れたら停止する
- 音声操作は専用キューで順に実行し、セッション準備前の操作は保留する

【決定】

- ゲームとホームの音声は iPhone の消音モードに従う(`.ambient`)。消音モード中も再生できるのは、動画の音声とおやすみ音源だけ(`.playback`)。ほかの用途で `.playback` を使わない(おやすみ音源は Phase 17.0 で例外に追加)
- 動画とおやすみ音源の停止時は `.ambient` に戻す
- ホームBGMはホームの表示中だけ再生する
- BGM を多重再生しない。1つのBGMにつきプレイヤーは1つとし、ホームBGMの開始時は他画面のBGMを止める
- 画面を離れるとき、アプリがバックグラウンドへ移るときは音声を止める。例外はおやすみ音源で、バックグラウンドと画面ロック中も続け、アプリ内のホームへ戻ると止める(Phase 17.0)
- ホームの背景動画は常にミュートし、オーディオセッションを変更しない

## 8. アセット管理

【現状】

- ゲーム用画像は `ILower/Assets.xcassets`、音声は `ILower/Sounds` の MP3
- ホーム画面用の元素材は `ホーム画面/`。カタログ外の PNG は `UIImage(named:)` で読む
- `おやすみ/` のファイル名は濁点の表現(NFDとNFC)が混在する。名前からパスを組み立てず、バンドルの一覧と `String` で比較して探す

【決定】素材の元ファイルを削除・上書きしない。改名が必要なときは参照も同時に直す。

【提案】`TouchPictureBook/` 内に MP4 を追加するときは、動画ライブラリに表示されてよいかを確認する(理由は次章)。

## 9. 動画再生

【現状】

- `VideoLibrary` はバンドル内の MP4 を列挙する。`mover` を含むパスを優先するコードがあるが、バンドルに階層が残らないため、実際には全 MP4 が対象になる
- 背景用の `home-background.mp4` と `睡眠ページ背景.mp4` はファイル名で除外している(`backgroundVideoFileNames`)
- 動画の再生は `VideoPlayerManager` が1つの `AVPlayer` で行う。`VideoHomeView` が所有する
- 「すべての動画」は最後まで再生すると終了し、プレイリストは先頭から繰り返す。シャッフルあり
- バックグラウンド移行時は一時停止し、再生画面を離れたら停止する

【決定】ホームの背景動画は `HomeBackgroundPlayer` で独立して管理し、`VideoPlayerManager` と共有しない。

## 10. プレイリストの永続化

【現状】

- `UserDefaults` のキー `video.playlists.v1` に JSON で保存する
- カバー画像は Application Support の `PlaylistCovers/<UUID>.cover`
- 動画の ID はファイル名(拡張子つき)。MP4 を改名・削除すると、保存済みプレイリストから外れて見える

## 11. チャイルドロック

子どもが誤ってホームへ戻るのを防ぐ既存機能。対象は「動画を見る」と「どうぶつタッチ」。

【決定】仕様(2026-12-25 によしとさんが確認)

- ホームへ戻る操作は、画面左上の戻るボタンに限定する
- 戻るボタンを押すと「ホームにもどりますか？」と確認する
- 「はい」で画面の再生・アニメーションを止めてホームへ戻る。「いいえ」で画面に留まる
- 3秒間操作がなければ確認だけを閉じ、画面に留まる。押し直すと新しく3秒を数える
- 左端などからのスワイプ、NavigationStack のインタラクティブ Pop、戻るボタン長押しの履歴メニューでホームへ戻らない
- 動画ライブラリより先の画面から戻る操作と、動画の全画面終了は制限しない
- おやすみのうたは保護者が操作する画面のため、対象にしない(Phase 17.0)

【現状】実装状況(コードで確認。実機・Simulatorの動作は未確認)

| 仕様 | 状況 |
| --- | --- |
| 左上の専用ボタン、確認、3秒で閉じる、多重表示の防止 | 実装あり |
| スワイプによるホーム復帰の無効化 | 実装あり。対象画面の表示中だけ、左端と画面全体の戻るジェスチャーを無効にする |
| 履歴メニューによる回避の防止 | 実装あり。動画ライブラリより先の画面は、標準の戻るボタンを `singleStepBackButton()` に置き換える |

- 共通実装は `Shared/Components/HomeExitConfirmation.swift` の `childLockedHomeExit(onExit:)`。画面固有の終了処理だけを `onExit` に渡し、確認処理を各画面に複製しない
- 動画ライブラリより先に画面を追加するときは `singleStepBackButton()` を付ける。付けないと標準の履歴メニューが現れる

## 12. 変更禁止事項

【決定】次は、明示の依頼がない限り変更しない。

- 既存の動画 MP4
- プレイリストの保存データ(キー、形式、保存場所を含む)
- しかけ絵本のゲームロジック
- どうぶつタッチの動物制御
- 音声管理の既存仕様
- ダークモード
- チャイルドロック
- Bundle Identifier、Signing 設定、Deployment Target
- 作業と無関係な未コミット差分

この一覧は 2026-12-25 の作業指示で示されたもの。長期ルールとしての継続は【提案】とする。

## 13. ビルド・検証

【決定】

- 通常はクレジットの節約を優先し、不要な Simulator 操作や画面録画をしない
- 「ビルド成功」と「実動作の確認成功」を分けて報告する。ビルドだけで動作確認済みとしない

【現状】この Mac では `xcode-select` が Command Line Tools を指すため、`DEVELOPER_DIR` を付けて実行する。`Untitled Project/` で実行する。

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project TouchPictureBook.xcodeproj -scheme TouchPictureBook -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/TouchPictureBook-dd CODE_SIGNING_ALLOWED=NO build
```

## 14. Git 運用

- 【現状】作業ブランチは `develop`、ほかに `main`。リモートは `origin`
- 【決定】実装、検証、文書更新、Commit、Push までを一連の開発工程とする(2026-12-26)。以前の「Commit と Push は明示の依頼があるときだけ」は廃止した

以下は、特記がなければ【決定】(2026-12-26)。

### 作業開始前の確認

- 現在のブランチ、`git status`、未コミット差分、直近のCommit履歴、リモートの設定を確認する
- 必要に応じて `git fetch` し、ローカルとリモートの差分を確認する。Pushされていても、別の作業環境が最新とは限らない
- ほかのAIやユーザーの変更の有無と、PROJECT_HANDOVER.md の記載が実際のGitと合うかを確認する

### ブランチ

原則 `develop` で開発する。ユーザーが指定したブランチがあれば、それを優先する。

次は、個別の指示なしに行わない。

- `main` へのマージと直接Push
- ブランチの削除
- Force Push、既存のCommit履歴の書き換え、破壊的な `reset`
- ほかのAIやユーザーの変更の破棄

### 標準の作業工程

1. 指示内容の確認
2. 既存仕様とソースコードの確認
3. 実装
4. 必要なビルドとテスト
5. 結果と差分の確認
6. 関連仕様書の更新
7. PROJECT_HANDOVER.md の更新
8. Commit対象ファイルの確認
9. Commit
10. GitHubへのPush
11. 完了報告

通常の開発では、CommitとPushの承認を毎回求めない。ユーザーが明示的に禁止したときは、その指示を優先する。文書だけの更新も、意味のある変更が終わればCommitとPushをしてよい。

### Commit

- 機能追加、仕様変更、不具合修正、フェーズなど、意味のある作業単位でまとめる
- メッセージは内容が分かる具体的なものにする。例: `feat: add bedtime sound screen`、`fix: resolve background audio interruption`、`docs: update project handover and development rules`
- 直前に差分を確認し、対象を選んでステージする。`git add .` を無条件に使わない
- 作業対象外の変更と、ほかのAIの作業途中の変更を含めない
- APIキー、パスワード、認証情報、秘密鍵、証明書、個人用設定、ビルド成果物、キャッシュ、一時ファイルを含めない
- 既存の未コミット差分は今回の変更と区別する。安全に分けられないときは、差分をそのまま残して報告する
- Commitハッシュを書き足すためだけの文書更新とCommitを繰り返さない。ハッシュとPush結果は完了報告に書く

### Push

次を確認してからPushする。

- 実装が完了し、必要なビルドと実施できるテストが済んでいる
- 重大な不具合が残っていない
- Commit対象が適切で、機密情報を含まない
- 引き継ぎ文書を更新した
- Push先のブランチが正しい

実機でしか確認できない項目が残っていても、ほかの検証が済み、既知の重大な問題がなければ、未検証事項を記録してPushしてよい。

### 大容量の素材

- Push前に、GitHubのファイルサイズ制限、`.gitignore`、Git LFSの利用状況、未追跡の素材、既存Commit内の大容量ファイル、リポジトリ容量への影響を確認する
- Pushを通すために、元の動画、音源、画像を無断で削除、圧縮、変換、改名しない
- Git LFSへの移行、履歴の書き換え、追加課金が必要な対応を独断で行わない
- 【現状】`mover/` の動画は、権利とGitでの扱いが未決定(PROJECT_HANDOVER.md の Q-02)。リポジトリは公開状態にある(2026-12-26 確認)
- 【提案】Q-02 が決まるまで、`mover/` の動画をCommitしない

### 競合とPushの失敗

- ほかのAIやユーザーの変更の保全を優先する。Force Push、他者の変更の破棄、強制 `reset`、内容を確認しない上書き、Pushを通すための無関係な変更で解決しない
- 軽微で安全な競合は解決してよい。仕様の判断が必要なとき、変更を失うおそれがあるときは報告する
- Pushに失敗したら原因を特定する。安全に解決できなければ、ローカルのCommitを残し、理由と解決案を報告する

### 既存の未コミット差分

- 【現状】ステージ済みと未ステージの変更が混在する。引数を付けない `git commit` は、無関係な257ファイルを巻き込む
- 【提案】整理が済むまでは、`git commit --only -- <対象ファイル>` で対象を限定し、`git show --stat` で結果を確認する

## 15. AI エージェントの作業ルール

【決定】

1. 作業開始時に PROJECT_HANDOVER.md とこの文書を確認する。
2. 変更前に既存コードと関連する設計を調査する。
3. 関係のないファイルを変更しない。
4. 未コミット差分を独断で破棄しない。
5. 既存の動作を維持する。
6. 明示の依頼がない大規模リファクタリングをしない。
7. ライブラリを追加するときは必要性を説明する。
8. 通常はクレジットの節約を優先し、不要な Simulator 操作や画面録画をしない。
9. ビルド成功と実動作確認成功を区別する。
10. 開発が完了したら、14章に従って Commit と Push まで行う(2026-12-26 変更)。
11. 終了時に、変更ファイル、修正内容、ビルド結果、未確認事項、Commit と Push の結果を報告する。
12. 仕様が変わったら、必要に応じて共通文書を更新する。
13. 作業の完了時と中断時、重要な決定のたびに PROJECT_HANDOVER.md を更新する。毎回の指示は不要。手順は CLAUDE.md と AGENTS.md にある。

既存ルールと矛盾する指示を受けたら、黙って置き換えずに報告する。

【決定】Claude Code と Codex の併用(2026-12-26)

- 同じファイルを同時に編集しない。作業開始時に、もう一方の差分を確認する
- もう一方が実装した機能を無断で作り直さない
- 共通ルールはこの文書に集約する。`AGENTS.md` と `CLAUDE.md` に異なる共通ルールを定義しない
- 開発完了時に、Gitと引き継ぎ文書の両方を更新する。交代するときは PROJECT_HANDOVER.md の26章と27章を更新する
