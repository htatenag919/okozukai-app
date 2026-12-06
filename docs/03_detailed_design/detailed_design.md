# おこづかい帳アプリ 詳細設計書（v0.3）

- 作成日: 2026-12-06
- 状態: **レビュー待ち**（PR が承認・マージされたら確定）。【要確認】D1〜D12 は決定済み（13章参照）。v0.3 で見直しの指摘を反映（15章）
- 元になる書類:
  - `docs/01_requirements/requirements.md`（v0.2、タグ `v0.2-requirements`）
  - `docs/02_basic_design/basic_design.md`（v0.2、タグ `v0.2-basic-design`）
- 詳細設計とは: 基本設計を「実装する人が迷わず書ける」ところまで細かくする工程。クラス、関数、入力チェック、メッセージ、ルールの書き方まで決める
- この書類で決めたことは、実装・単体テストの前提になる

---

## 1. 設計方針とアーキテクチャ

### 1.1 基本の考え方
基本設計 5章の3層を、そのまま守る。

| 層 | 役割 | 置き場所 |
|---|---|---|
| 画面（ui） | 表示と入力の受け取りだけ。判断や通信はしない | `app/lib/ui/` |
| 状態・処理（state） | 選んだ月、一覧、保存中かどうか、などの持ち主 | `app/lib/state/` |
| データ取得（data） | Firebase と集計 API との通信だけ | `app/lib/data/` |

- 上の層は、下の層だけを使う（画面 → 状態 → データ取得）。逆向きには使わない
- 通信の部分（data 層）を作り替えられるようにして、単体テストでは偽物（モック）に差し替える
- 入力チェック（validation）と、データの型（models）は、どの層からも使える

### 1.2 Flutter アプリのフォルダ構成（`app/lib/`）

```
app/lib/
├── main.dart                        起動。Firebase の初期化
├── app.dart                         MaterialApp。ログイン状態で最初の画面を決める
├── models/                          データの型
│   ├── category.dart                Category（enum）
│   ├── expense.dart                 Expense
│   ├── year_month.dart              YearMonth
│   └── summary.dart                 Summary、CategoryTotal
├── validation/                      入力チェック
│   ├── auth_validator.dart          AuthValidator
│   └── expense_validator.dart       ExpenseValidator
├── data/                            データ取得層
│   ├── auth_repository.dart         AuthRepository、AuthFailure
│   ├── expense_repository.dart      ExpenseRepository
│   └── summary_api_client.dart      SummaryApiClient、ApiFailure
├── state/                           状態・処理層
│   ├── auth_providers.dart          authStateProvider、AuthController
│   ├── selected_month_provider.dart SelectedMonthNotifier
│   ├── expense_providers.dart       expenseListProvider、monthTotalProvider、ExpenseFormController
│   └── summary_providers.dart       summaryProvider
└── ui/                              画面層
    ├── splash_page.dart             S-01
    ├── login_page.dart              S-02
    ├── sign_up_page.dart            S-03
    ├── home_shell.dart              下のタブ（一覧 / 集計）
    ├── expense_list_page.dart       S-04
    ├── expense_form_page.dart       S-05
    ├── summary_page.dart            S-06
    └── widgets/
        ├── month_selector.dart      前月/翌月の切り替え部品
        ├── error_view.dart          エラーメッセージ＋再読み込みボタン
        └── category_pie_chart.dart  円グラフ
```

テストは `app/test/` に、`lib/` と同じ構成で置く（例: `app/test/validation/expense_validator_test.dart`）。

### 1.3 集計API のフォルダ構成（`api/`）

```
api/
├── src/
│   ├── index.ts        Hono アプリ。GET /summary を登録
│   ├── auth.ts         authMiddleware、verifyIdToken
│   ├── month.ts        parseMonth、monthRange
│   ├── firestore.ts    fetchMonthlyExpenses
│   ├── summary.ts      aggregate
│   ├── errors.ts       ApiError、toErrorResponse
│   └── types.ts        型定義（Env、Summary など）
├── test/               単体テスト（vitest）
├── wrangler.toml       Workers の設定（FIREBASE_PROJECT_ID など、秘密でない値だけ）
├── package.json
└── tsconfig.json       strict を有効にする
```

### 1.4 図で見る（UML）
クラスと処理の流れは、PlantUML の図にした。9章を見る。

---

## 2. 技術選定（D1〜D3、D7、D8）

### 2.1 Flutter（`app/`）

| 項目 | おすすめ | 理由 |
|---|---|---|
| 状態管理（D1・**決定**） | **Riverpod**（`flutter_riverpod`） | 「状態」と「通信」の分け方が、1.1 の3層と合う。モックへの差し替えもしやすい。ゆきさんが「おすすめの Riverpod に合わせる」と決めた（2026-12-06） |
| 円グラフ（D2） | **`fl_chart`** | 円グラフ（PieChart）が標準でできて、よく使われている |
| 画面遷移（D3） | **標準の Navigator** | 画面が6つだけ。ログイン状態で最初の画面を切り替える方式（5.1）なので、`go_router` は大げさ |
| API 通信 | `http` | 通信は GET が1つだけ |
| 日付・金額の表示 | `intl` | 「12,800円」「12/05」の書式用 |
| モック（テスト用） | `mocktail` | data 層を偽物に差し替える |

使うパッケージ（バージョンは、環境構築のときに最新の安定版を調べて決める）:
`firebase_core`、`firebase_auth`、`cloud_firestore`、`flutter_riverpod`、`fl_chart`、`http`、`intl`、`mocktail`（開発用）

### 2.2 集計API（`api/`）

| 項目 | おすすめ | 理由 |
|---|---|---|
| トークン検証（D7） | **`jose`** | Workers で動く。Google の公開鍵（JWKS）での署名確認ができる |
| テスト | **`vitest`** | TypeScript にそのまま使える |
| Firestore との通信 | `fetch`（標準）で REST API を直接呼ぶ | 追加のライブラリが不要。Firebase の管理者用 SDK は、Workers で使いにくく、秘密鍵も必要になる |

### 2.3 設定の渡し方（D8）
- アプリ: 集計 API の URL は、`--dart-define=SUMMARY_API_BASE_URL=...` で渡す（コードに書かない。秘密ではないが、環境ごとに変わる）
- API: `FIREBASE_PROJECT_ID` を `wrangler.toml` の `[vars]` に書く（秘密ではない。NFR-SEC-04）

### 2.4 Firebase の設定ファイル（D12）
- `flutterfire configure` で作られる次のファイルには、Firebase の API キーが入っている。**コミットしない**（`.gitignore` に入れる）
  - `app/lib/firebase_options.dart`
  - `app/android/app/google-services.json`
  - `app/ios/Runner/GoogleService-Info.plist`
- 公式には、このキーは秘密情報ではない（データはセキュリティルールで守る）。ただ、CLAUDE.md の「API キーはコミットしない」に合わせる
- このため、リポジトリを取ってきただけではビルドできない。README に、作り直す手順（Firebase CLI でログイン → `flutterfire configure`）を書く
- ファイルの場所は、`flutterfire configure` の実際の出力に合わせて、環境構築のときに確かめる

---

## 3. データモデル（`app/lib/models/`）

### 3.1 Category
| 値 | Firestore に保存する文字列（key） | 表示名（label） |
|---|---|---|
| `food` | `"food"` | 食費 |
| `daily` | `"daily"` | 日用品 |
| `transport` | `"transport"` | 交通 |
| `hobby` | `"hobby"` | 趣味 |
| `other` | `"other"` | その他 |

- 表示の並び順は上の表のとおり
- `Category.fromKey(String)`: 文字列から Category を作る。知らない文字列のときは例外にする（データが壊れているサイン）

### 3.2 Expense
| 項目 | 型 | 内容 |
|---|---|---|
| id | `String?` | Firestore の自動 ID。新規作成前は `null` |
| amount | `int` | 1〜999,999 |
| category | `Category` | |
| date | `DateTime` | 日付だけを使う（時刻は 0 時固定） |
| memo | `String` | 空文字でもよい（任意項目は、空のときも `""` で保存する） |
| isPending | `bool` | まだサーバーに届いていない（端末の中にだけある）とき `true`。Firestore には保存しない（読み取り専用。5.9） |

- `toFirestore()`: `{amount, category: key, date: "YYYY-MM-DD", memo}` の Map にする。`id` は含めない
- `Expense.fromFirestore(doc)`: ドキュメントから作る。`date` は文字列 → `DateTime` に直す。`isPending` は `doc.metadata.hasPendingWrites` から入れる
- 日付の文字列は `yyyy-MM-dd`（`intl` の `DateFormat`）。基本設計 Q3 のとおり

### 3.3 YearMonth
| メンバー | 内容 |
|---|---|
| `year`、`month` | 年と月（`month` は 1〜12） |
| `YearMonth.now()` | 今月 |
| `YearMonth.parse("2026-12")` | 文字列から作る。形式が正しくなければ例外 |
| `previous()`、`next()` | 前月、翌月（12月の翌月は翌年の1月） |
| `startDate()` | 月初の文字列。例 `"2026-12-01"` |
| `endDateExclusive()` | 翌月初の文字列。例 `"2027-01-01"` |
| `toString()` | `"2026-12"` |

月の取り出しは、`startDate() <= date < endDateExclusive()`（基本設計 3.2）。

### 3.4 Summary と CategoryTotal
API のレスポンスと同じ形（基本設計 4.2）。

| 型 | 項目 |
|---|---|
| `Summary` | `month`（文字列）、`total`（int）、`byCategory`（`CategoryTotal` のリスト。5カテゴリすべて） |
| `CategoryTotal` | `category`、`amount`（int） |

---

## 4. 入力チェックの仕様（`app/lib/validation/`）

チェック関数は、問題があればエラー文言（`String`）を、なければ `null` を返す。文言は固定で、テストでそのまま確認できるようにする。

### 4.1 支出（ExpenseValidator）— FR-EXP-02

| 項目 | 条件 | エラー文言 |
|---|---|---|
| 金額 | 空 | 金額を入力してください |
| 金額 | 整数でない（小数、文字、全角など） | 金額は整数で入力してください |
| 金額 | 1 未満、または 999,999 より大きい | 金額は1〜999,999円で入力してください |
| カテゴリ | 未選択 | カテゴリを選んでください |
| 日付 | 今日より後 | 未来の日付は選べません |
| メモ | 50文字を超える | メモは50文字以内で入力してください |

- 入力欄の金額は、数字キーボードにして、数字以外を入力できなくする。それでも、チェック関数は文字列を受け取って判定する
- 日付選択は、選べる最後の日を「今日」にする。それでもチェック関数で確かめる（二重の守り）
- メモの文字数は、Unicode のコードポイント数（Dart の `runes.length`）で数える
- 入力欄（`TextField`）の `maxLength` は**使わない**。`maxLength` は見た目の1文字（書記素）で数えるので、家族の絵文字のように複数のコードポイントでできた文字で、チェック関数と結果が食い違うため
- Firestore ルールの `size()` の数え方がコードポイント数と同じかは、ルールのテスト（7.3）で絵文字を使って確かめる。食い違うと、アプリのチェックを通った支出がルールで拒否される。5.9 のとおり、拒否にはあとから気づく形になるので、特に大事
- カテゴリは、**初期状態を未選択にする**（D5）。初期値があると「必須項目が空」のテストができないため

### 4.2 認証（AuthValidator）— FR-AUTH-01、02

| 項目 | 条件 | エラー文言 |
|---|---|---|
| メールアドレス | 空 | メールアドレスを入力してください |
| メールアドレス | `@` を含まないなど、形式が明らかに違う | メールアドレスの形式が正しくありません |
| パスワード | 空 | パスワードを入力してください |
| パスワード | 6文字未満（新規登録のときだけ） | パスワードは6文字以上にしてください |

- パスワードの条件は、Firebase の既定（6文字以上）だけにする（D4）
- 形式の細かい確認は、Firebase に任せる。アプリ側は「明らかな間違い」だけ止める

---

## 5. 画面の詳細

### 5.1 最初の画面の決め方（S-01、FR-AUTH-05）
`app.dart` で `authStateProvider` を見て、最初の画面を切り替える。

| `authStateProvider` の状態 | 表示する画面 |
|---|---|
| 読み込み中（最初の通知を待っている） | S-01 起動画面 |
| ログインしていない（`null`） | S-02 ログイン画面 |
| ログイン中 | `HomeShell`（S-04 一覧が最初のタブ） |

- Firebase Authentication は、ログイン状態を端末に保存する。アプリを開き直しても、ログアウトしていなければ `null` にならない（FR-AUTH-05）
- ログイン・登録・ログアウトの成功後は、画面を直接切り替えない。`authStateProvider` が変わって、自動で切り替わる
- **注意**: S-03（新規登録）は S-02 の上に重ねて開く。登録に成功したら、`Navigator.popUntil`（最初の画面まで戻る）で S-03 を閉じる。閉じないと、一覧画面の上に S-03 が残る

### 5.2 S-02 ログイン画面（FR-AUTH-02、03）
| 項目 | 内容 |
|---|---|
| 部品 | メールアドレス欄、パスワード欄（伏せ字）、「ログイン」ボタン、「新規登録はこちら」リンク |
| 使う状態 | `AuthController`（`signIn`） |
| 入力チェック | `AuthValidator`（メールの形式、パスワードが空でないこと） |
| 通信中 | ボタンを無効にして、インジケーターを出す（NFR-UX-01） |
| 失敗したとき | 6章のメッセージを、画面の上のほうに表示する。この画面のまま（FR-AUTH-03） |
| 成功したとき | `authStateProvider` が変わり、自動で一覧に切り替わる |

### 5.3 S-03 新規登録画面（FR-AUTH-01）
| 項目 | 内容 |
|---|---|
| 部品 | メールアドレス欄、パスワード欄、「登録」ボタン、「ログインに戻る」リンク |
| 使う状態 | `AuthController`（`signUp`） |
| 入力チェック | `AuthValidator`（パスワードは6文字以上も確認） |
| 失敗したとき | 6章のメッセージを表示する |
| 成功したとき | 5.1 の注意のとおり、`popUntil` で画面を閉じる。一覧に切り替わる |

### 5.4 S-04 一覧画面（FR-LIST-01〜04、FR-AUTH-04）
| 項目 | 内容 |
|---|---|
| 部品 | 上部バー（右上に「ログアウト」メニュー）、`MonthSelector`、月の合計、支出の一覧、＋ボタン |
| 使う状態 | `selectedMonthProvider`、`expenseListProvider`、`monthTotalProvider`、`AuthController`（`signOut`） |
| 一覧の行 | 日付（`MM/dd`）、カテゴリ名、メモ（あれば）、金額（`12,800円` の書式）。まだサーバーに届いていない支出（`isPending`）には「未送信」の小さな印を付ける（5.9） |
| 並び順 | 日付の新しい順。同じ日付のときの順番は決めない（Firestore の取得順） |
| 月の合計 | `monthTotalProvider`。一覧の金額の合計（FR-LIST-02） |
| 0件のとき | 「まだ記録がありません」（FR-LIST-03）。合計は 0円 |
| 通信中 | 一覧の場所にインジケーター（NFR-UX-01） |
| エラー | `ErrorView`（メッセージ＋「再読み込み」ボタン）。アプリは落とさない（NFR-UX-02） |
| 行をタップ | S-05 を編集モードで開く |
| ＋ボタン | S-05 を新規モードで開く |
| ログアウト | `signOut` を呼ぶ。`authStateProvider` が `null` になり、S-02 に切り替わる（FR-AUTH-04） |

- 一覧は、Firestore の「変更があったら通知される仕組み（スナップショット）」で受け取る（D10）。保存・削除すると、一覧が自動で更新される
- 月を切り替えたとき、新しい月の一覧を取り直す
- 通信がないときは、端末に残っている分（キャッシュ）を表示する。キャッシュが空なら「まだ記録がありません」になる。エラーにはならない（5.9）

### 5.5 S-05 支出入力画面（FR-EXP-01〜04）
| 項目 | 内容 |
|---|---|
| 部品 | 金額欄、カテゴリ選択（5つのチップ）、日付選択、メモ欄、「保存」ボタン、「削除」ボタン（編集時のみ） |
| 使う状態 | `ExpenseFormController`（`save`、`delete`） |
| 新規モード | 金額は空、カテゴリは未選択、日付は今日、メモは空 |
| 編集モード | 選んだ支出の値を入れた状態で開く |
| 日付選択 | 選べる範囲は 2000年1月1日〜今日（`showDatePicker` の `firstDate` / `lastDate`） |
| 入力チェック | 「保存」を押したとき、`ExpenseValidator` で全項目を確認。エラーは、項目の近くに赤字で表示して、保存しない（FR-EXP-02） |
| 保存中 | ボタンを無効にする（二重登録の防止）。端末の中への書き込みは一瞬で終わるので、インジケーターは出さない |
| 保存 | 端末の中への書き込みを頼んだら、**サーバーの返事を待たずに**画面を閉じて一覧に戻る。一覧にはすぐ出る（FR-EXP-01、03）。サーバーへの送信は SDK に任せる（5.9） |
| 保存の失敗 | 通信がないことでは失敗しない（5.9）。あとからサーバーに拒否されたとき（ルール違反など）は、SnackBar（画面下の短いお知らせ）で「保存できなかった支出があります」と出す（NFR-UX-02） |
| 削除 | 「削除」ボタン → 確認ダイアログ「この支出を削除しますか？」（「キャンセル」「削除する」）→ 「削除する」で削除して一覧に戻る（FR-EXP-04）。保存と同じく、サーバーの返事は待たない |

### 5.6 S-06 集計画面（FR-SUM-01〜04）
| 項目 | 内容 |
|---|---|
| 部品 | `MonthSelector`、円グラフ（`CategoryPieChart`）、カテゴリごとの凡例（名前・金額・割合） |
| 使う状態 | `selectedMonthProvider`、`summaryProvider` |
| 取得 | 集計タブを選んだとき、月を切り替えたとき、API から取る（FR-SUM-04）。`HomeShell` が、集計タブが選ばれるたびに `ref.invalidate(summaryProvider)` で取り直させる。タブの作り方（`IndexedStack` など）に関係なく、一覧での登録・削除が反映される。まだサーバーに届いていない支出は、集計に入らない（5.9） |
| グラフ | 金額が 1 円以上のカテゴリだけを描く。割合は `金額 ÷ total` を四捨五入して整数%にする（FR-SUM-01） |
| データなし | `total` が 0 のとき、グラフの代わりに「データがありません」（FR-SUM-03） |
| 通信中 | インジケーター（NFR-UX-01） |
| エラー | `ErrorView`。401 のときは「ログインし直してください」、それ以外は「集計を取得できませんでした」。アプリは落とさない（NFR-UX-02） |

- 割合を四捨五入するので、合計が 100% にならないことがある。許容する

### 5.7 選んだ月の共有（基本設計 Q2）
- `selectedMonthProvider`（`SelectedMonthNotifier`）が `YearMonth` を1つだけ持つ。初期値は `YearMonth.now()`
- S-04 と S-06 の `MonthSelector` は、どちらもこの状態を読み書きする。片方で月を変えると、もう片方も同じ月になる
- ログアウトしたら、状態を捨てる（次にログインした人が前の月を引き継がない）。仕組みは 5.8

### 5.8 ログイン中のユーザーと状態の関係（FR-AUTH-04、NFR-SEC-01）
- uid は `authStateProvider` から取る。uid が要る状態（`expenseListProvider`、`ExpenseFormController`）と、ユーザーごとに持つ状態（`SelectedMonthNotifier`）は、`authStateProvider` を見る（`ref.watch`）
- ログイン・ログアウトでユーザーが変わると、これらの状態は自動で作り直される。前のユーザーの一覧の購読（変更の通知の受け取り）は止まり、月は今月に戻る
- uid が `null`（ログアウト中）のときは、一覧は空のリストにして Firestore を読まない。保存・削除もしない
- ログアウトした瞬間に、前のユーザーの購読が権限エラーを受け取ることがある。画面はすでに S-02 に切り替わっているので、表示はしない。アプリが落ちないことを、単体テストで確かめる（10.1）

### 5.9 通信がないときの書き込み（D11、NFR-UX-02、OUT-07）
- Firestore の SDK は、通信がないときの書き込み（追加・更新・削除）をエラーにしない。端末の中にためて、通信が戻ると自動でサーバーに送る
- 書き込みの `Future` は、**サーバーに届くまで終わらない**。待つと、機内モードでは保存中の表示が終わらない。時間切れでエラーにすると、ためた書き込みはあとで送られるので、ユーザーがやり直したときに同じ支出が2件になる
- そのため、**書き込みの `Future` は待たない**（`unawaited`）。新規作成は、先に `collection.doc()` で ID を作ってから `set()` する。ID が端末で決まるので、あとから送られても1件のまま
- 書き込んだ支出は、すぐ一覧に出る（スナップショットは、端末の中の変更も通知する）。まだサーバーに届いていない支出は `isPending` が `true` になり、「未送信」の印が付く。届くと印が消える
- `Future` が失敗したとき（ルール違反など）は、端末の中の変更が取り消されて、一覧から消える。失敗時の処理（`catchError`）で、SnackBar「保存できなかった支出があります」を出す。アプリのチェックとルールを同じ内容にしているので、ふつうは起きない
- 送信前の支出は、アプリを閉じても端末の中に残り、次に開いたときに送られる
- 未送信の支出は、集計 API の結果には入らない（API はサーバーのデータを読むため）。送られたあとに集計タブを開き直すと入る
- 読み取りも、通信がないときはキャッシュから表示する（5.4）。集計 API は通信がないと失敗するので、`ErrorView` を出す（5.6）

---

## 6. 認証エラーのメッセージ（FR-AUTH-03）

`AuthRepository` が、Firebase のエラーコードを `AuthFailure`（日本語のメッセージ入り）に変える。

| Firebase のエラーコード | 表示するメッセージ |
|---|---|
| `invalid-email` | メールアドレスの形式が正しくありません |
| `user-not-found`、`wrong-password`、`invalid-credential` | メールアドレスまたはパスワードが違います |
| `email-already-in-use` | このメールアドレスは登録済みです |
| `weak-password` | パスワードは6文字以上にしてください |
| `network-request-failed` | 通信できませんでした。通信環境を確認してください |
| `too-many-requests` | 試行回数が多すぎます。しばらくしてからお試しください |
| 上記以外 | エラーが発生しました。もう一度お試しください |

- 「メールアドレスが違う」と「パスワードが違う」を、メッセージで分けない（登録の有無を外から推測されないため）
- エラーコードの実際の値は、実装のときに Firebase の仕様で確かめる

---

## 7. Firestore セキュリティルール

### 7.1 ルール案（`firestore.rules`）
基本設計 3.3 の方針を、実際の書き方にした。

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    function isOwner(uid) {
      return request.auth != null && request.auth.uid == uid;
    }

    function isValidExpense(d) {
      return d.keys().hasAll(['amount', 'category', 'date', 'memo'])
        && d.keys().hasOnly(['amount', 'category', 'date', 'memo'])
        && d.amount is int
        && d.amount >= 1 && d.amount <= 999999
        && d.category in ['food', 'daily', 'transport', 'hobby', 'other']
        && d.date is string
        && d.date.matches('^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
        && d.memo is string
        && d.memo.size() <= 50;
    }

    match /users/{uid}/expenses/{expenseId} {
      allow read, delete: if isOwner(uid);
      allow create, update: if isOwner(uid) && isValidExpense(request.resource.data);
    }

    // 上記以外はルールがない = すべて拒否される
  }
}
```

### 7.2 このルールでできないこと
- **未来の日付の拒否**: 文字列の日付と現在時刻を、日本時間で比べるのは難しい。アプリ側のチェックだけにする（FR-EXP-02 の「未来日付は不可」）
- **存在しない日付（`2026-13-45` など）の拒否**: 形（`NNNN-NN-NN`）しか見ない。アプリが正しい日付しか作らないので、許容する
- いずれも、自分1人のアプリなので、被害は自分の表示が乱れる程度。許容する範囲として、ここに記録しておく

### 7.3 ルールのテスト方針
- Firebase Local Emulator Suite（手元で動かす Firestore の模擬環境）と `@firebase/rules-unit-testing` を使う。無料で、カード登録も要らない（NFR-COST-01）
- 確かめること（NFR-SEC-01、NFR-SEC-02）:
  - 本人は、自分の支出を作成・読み取り・更新・削除できる
  - 他のユーザーの支出は、読み取りも書き込みもできない
  - ログインしていないと、何もできない
  - 範囲外の値（金額 0 / 1,000,000、カテゴリ違い、メモ51文字、項目の過不足）は、作成・更新できない
  - メモに絵文字を含めたとき、50文字の数え方が、アプリ（4.1）とずれていないか
- どの工程でテストするかは、テスト工程の書類（`docs/04_test/`）で決める

---

## 8. 集計API の詳細

### 8.1 処理の順番
`GET /summary?month=YYYY-MM` は、次の順で処理する。

| 順 | 処理 | 失敗したとき |
|---|---|---|
| 1 | ID トークンを検証して、`uid` を取り出す（`authMiddleware`） | 401 `UNAUTHORIZED`（FR-API-02） |
| 2 | `month` の形式を確認する（`parseMonth`） | 400 `INVALID_MONTH`（FR-API-03） |
| 3 | 本人のトークンで Firestore から、その月の支出を取る（`fetchMonthlyExpenses`） | 502 `UPSTREAM_ERROR` |
| 4 | カテゴリ別に合計する（`aggregate`） | - |
| 5 | 200 で返す | - |

- **認証（401）を先にして、月の形式（400）を後にする**。トークンがない人に、API の入力ルールを教えないため
- どこにも当てはまらない予期しない失敗は、500 `INTERNAL`

### 8.2 ID トークンの検証（`auth.ts`、D7）
- ヘッダー `Authorization: Bearer <トークン>` を読む。ヘッダーがない、`Bearer ` で始まらない、トークンが空、のときは 401
- `jose` で、Google の公開鍵（JWKS）を使って署名を確認する
  - 鍵の場所: `https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com`
  - 確認する項目: 署名（RS256）、期限（`exp` が未来）、発行時刻（`iat` が過去）、ログイン時刻（`auth_time` が過去）、発行元（`iss` が `https://securetoken.google.com/<プロジェクトID>`）、宛先（`aud` が `<プロジェクトID>`）、`sub`（= `uid`）が空でないこと
  - `jose` が自動で確かめない項目（`auth_time` など）は、自分のコードで確かめる。どれを `jose` が確かめるかは、実装のときに確認する
- 公開鍵は、Workers の中でキャッシュされる（`jose` の `createRemoteJWKSet`）。毎回取りに行かない
- **公開鍵は引数で渡す**: `verifyIdToken(token, projectId, keySet)`。本番では `createRemoteJWKSet` で作った Google の鍵を渡す。単体テストでは、`jose` の `generateKeyPair` で作ったテスト用の鍵（`createLocalJWKSet`）を渡す。テスト用の鍵なら、正しいトークン・期限切れ・発行元違いなどを自由に作れる（10.2）
- 上記は、Firebase の公式の説明に基づく。実装のときに、公式ドキュメントで最新の内容を確かめる

### 8.3 month の検証（`month.ts`）
| 入力 | 結果 |
|---|---|
| `2026-12` | OK |
| `2026-13`、`2026-00` | 400（月が 1〜12 でない） |
| `abc`、`2026-1`、`202612`、空、未指定 | 400（形式が `NNNN-NN` でない） |

- 形式は、正規表現 `^\d{4}-\d{2}$` で確かめて、月が 1〜12 か確かめる

### 8.4 Firestore からの取得（`firestore.ts`）
- 呼び出し: `POST https://firestore.googleapis.com/v1/projects/{プロジェクトID}/databases/(default)/documents/users/{uid}:runQuery`
- ヘッダー: `Authorization: Bearer <ユーザーの ID トークン>`（本人のトークン。基本設計 4.4）
- 本文（条件）: コレクション `expenses`、`date >= 月初` かつ `date < 翌月初`（文字列の比較）
- 返ってくる値は、型つきの形（例: `{"amount": {"integerValue": "850"}}`）。`integerValue` は**文字列**で返るので、数値に直す
- 該当なしのときは、`document` を含まない要素が1つ返る。これを「0件」として扱う
- 通信失敗、HTTP エラー（401、403、5xx）は、すべて 502 `UPSTREAM_ERROR`
- 実際のレスポンスの形は、実装のときに確かめる

### 8.5 集計（`summary.ts`）
- `aggregate(month, records)`: 5カテゴリを固定の順（food, daily, transport, hobby, other）で並べ、それぞれ合計する。支出がないカテゴリは `0`（基本設計 Q5）
- `total` は、5カテゴリの合計
- 知らないカテゴリの文字列が入っていたデータは、無視して、数に入れない（ルールで防いでいるが、念のため）

### 8.6 エラーの本文の形（D6）
```json
{ "error": { "code": "INVALID_MONTH", "message": "month は YYYY-MM の形式で指定してください" } }
```

| ステータス | code | message |
|---|---|---|
| 401 | `UNAUTHORIZED` | 認証が必要です |
| 400 | `INVALID_MONTH` | month は YYYY-MM の形式で指定してください |
| 502 | `UPSTREAM_ERROR` | データの取得に失敗しました |
| 500 | `INTERNAL` | サーバーでエラーが発生しました |

- アプリは、ステータスコードで分岐する。`message` は、画面には出さず、デバッグ用にする（画面の文言はアプリ側で持つ）

### 8.6.1 型の方針
- `any` を使わない（CLAUDE.md）。`tsconfig.json` で `"strict": true`
- 外から来る値（クエリ、トークンの中身、Firestore のレスポンス）は、`unknown` で受けて、確認してから型をつける

### 8.7 設定
- 環境変数 `FIREBASE_PROJECT_ID`（`wrangler.toml` の `[vars]`）。秘密情報ではない
- API は、サービスアカウントの鍵などの秘密情報を持たない（NFR-SEC-04）
- アプリからの通信は HTTPS のみ。CORS（ブラウザ向けの制限）の設定は、アプリが Android / iOS なので要らない

---

## 9. UML 図（PlantUML）

図は `docs/03_detailed_design/uml/` に置く。

| ファイル | 種類 | 何が分かるか | 対応する要件 |
|---|---|---|---|
| `class_app.puml` | クラス図 | Flutter アプリのクラスと、3層のつながり。層ごとに色分け | FR-AUTH、FR-EXP、FR-LIST、FR-SUM |
| `class_api.puml` | クラス図 | 集計 API の部品（ファイル）と型の関係 | FR-API-01〜04 |
| `seq_summary.puml` | シーケンス図 | 集計画面を開いてから、グラフが出るまで。401 / 400 / 502 の分岐つき | FR-SUM-01〜04、FR-API-01〜04 |
| `seq_expense_create.puml` | シーケンス図 | 支出を保存してから、一覧に反映されるまで。入力エラーと保存失敗の分岐つき | FR-EXP-01、02、05、FR-LIST-01、02 |

### 読み方
- クラス図の色: 水色 = 画面、緑 = 状態・処理、黄 = 入力チェック、ピンク = データ取得、紫 = データの型、灰色 = 外部サービス
- 矢印: 点線の矢印（`..>`）は「使う」、線の先が菱形（`*--`）は「持っている」
- `<<S-04>>` のような印は、基本設計の画面ID。対応する要件番号は、クラス図ではクラスの中の「要件:」の行、シーケンス図では `note`（黄色の付せん）に書いた
- クラス図は、おすすめ案（Riverpod など、2章）が前提。選定が変わったら描き直す

### 見る方法
GitHub 上では PlantUML の図は表示されない（コードのまま見える）。次のどちらかで見る。

1. **VS Code の拡張「PlantUML」（jebbs.plantuml）を使う**（おすすめ）: `.puml` を開いて、`Option+D` でプレビュー。ゆきさんの Mac に入っている
2. コマンドで画像にする（Java が `PATH` に入っていないため、場所を指定する）:
   ```
   PATH="/opt/homebrew/bin:$PATH" /opt/homebrew/opt/openjdk/bin/java -Djava.awt.headless=true \
     -jar ~/.vscode/extensions/jebbs.plantuml-2.18.1/plantuml.jar -tsvg -o <出力先> docs/03_detailed_design/uml/*.puml
   ```
   拡張のバージョンを上げると、`jar` の場所（フォルダ名）が変わる

### 文法チェックの結果（2026-12-06）
上のコマンド（PlantUML 1.2024.3、OpenJDK 27、Graphviz）で、4つの図を SVG と PNG に変換した。**変換エラーはなかった。** 画像を開いて、見た目も確かめた。
- `class_app.puml`: 要件番号のメモ（`note`）を、右に長く広がって読みにくかったので、クラスの中の「要件:」の行に変えた
- `seq_summary.puml`、`seq_expense_create.puml`、`class_api.puml`: そのまま
- v0.3 で `class_app.puml`、`class_api.puml`、`seq_expense_create.puml` を直したあと、4つとももう一度変換した。**変換エラーはなく**、画像で見た目も確かめた

---

## 10. 単体テストの対象

テストケース（具体的な入力と期待値）は、`docs/04_test/` の工程で書く。ここでは、**何をテストするか**を決める。

### 10.1 Flutter（`app/test/`）
| 対象 | 確かめること | 対応する要件 |
|---|---|---|
| `ExpenseValidator` | 4.1 の表の各条件。金額の境界（0、1、999,999、1,000,000）、メモの境界（50、51文字）、日付の境界（今日、明日） | FR-EXP-02 |
| `AuthValidator` | 4.2 の表の各条件 | FR-AUTH-01〜03 |
| `YearMonth` | `previous` / `next`（年またぎ）、`startDate` / `endDateExclusive`、`parse` の失敗 | FR-LIST-04、FR-SUM-02 |
| `Expense` | `toFirestore` / `fromFirestore` の往復で値が変わらない | FR-EXP-05 |
| `AuthRepository` | 6章のエラーコード → メッセージの変換 | FR-AUTH-03 |
| `monthTotalProvider` | 一覧の合計が正しい。0件のとき 0 | FR-LIST-02、03 |
| `SelectedMonthNotifier` | 前月・翌月で値が変わる | FR-LIST-04、FR-SUM-02 |
| 状態の作り直し（5.8） | ユーザーが変わると、月が今月に戻る。ログアウト中は一覧が空で、Firestore を読まない。ログアウト直後の権限エラーで落ちない | FR-AUTH-04、NFR-SEC-01、NFR-UX-02 |
| `ExpenseFormController`（5.9） | 書き込みの返事を待たずに完了になる。書き込みが失敗したら、お知らせを出す（data 層はモック） | FR-EXP-01、03、04、NFR-UX-02 |
| 画面（ウィジェットテスト） | 0件のメッセージ、データなしのメッセージ、エラー表示、削除の確認ダイアログ | FR-LIST-03、FR-SUM-03、FR-EXP-04、NFR-UX-02 |

### 10.2 集計 API（`api/test/`）
| 対象 | 確かめること | 対応する要件 |
|---|---|---|
| `parseMonth` | 8.3 の表の各入力 | FR-API-03 |
| `monthRange` | 月初と翌月初（12月 → 翌年の1月） | FR-API-01 |
| `aggregate` | カテゴリ別の合計、0 円のカテゴリも含む、総合計、知らないカテゴリの無視 | FR-API-01 |
| `verifyIdToken` / `authMiddleware` | テスト用の鍵（8.2）で作ったトークンで確かめる。正しいトークンで uid が取れる。トークンなし、形式違い、署名違い、期限切れ、発行元違い、宛先違いで 401 | FR-API-02 |
| `GET /summary`（ハンドラ全体） | 8.1 の順番どおりに、200 / 400 / 401 / 502 を返す。Firestore との通信は偽物にする | FR-API-01〜03 |

### 10.3 Firestore ルール
7.3 のとおり。

---

## 11. 要件と設計の対応表

| 要件番号 | 詳細設計の場所 |
|---|---|
| FR-AUTH-01 | 4.2、5.3、6章、`class_app.puml` |
| FR-AUTH-02、03 | 4.2、5.2、6章 |
| FR-AUTH-04 | 5.4（ログアウト） |
| FR-AUTH-05 | 5.1 |
| FR-EXP-01 | 5.5、`seq_expense_create.puml` |
| FR-EXP-02 | 4.1、5.5、7.1 |
| FR-EXP-03 | 5.5（編集モード） |
| FR-EXP-04 | 5.5（削除の確認ダイアログ） |
| FR-EXP-05 | 3.2、`seq_expense_create.puml`（Firestore に保存） |
| FR-LIST-01〜03 | 5.4、5.7、3.3 |
| FR-LIST-04 | 5.4、5.7 |
| FR-SUM-01〜03 | 5.6、`seq_summary.puml` |
| FR-SUM-04 | 5.6、8章 |
| FR-API-01 | 8.4、8.5 |
| FR-API-02 | 8.1、8.2 |
| FR-API-03 | 8.1、8.3 |
| FR-API-04 | 7.1、8.4 |
| NFR-COST-01、02 | 2章（使うものはすべて無料）、7.3（エミュレータ）、8.7 |
| NFR-SEC-01、02 | 7章 |
| NFR-SEC-03 | 2.1（`firebase_auth` はメール/パスワードのみ使う） |
| NFR-SEC-04 | 2.3、2.4、8.2、8.7 |
| NFR-PERF-01 | 5.4・5.6（取得は月単位。集計は API 1回）。実測は総合テスト |
| NFR-UX-01 | 5.2〜5.6（通信中のインジケーター） |
| NFR-UX-02 | 5.4〜5.6（エラー表示）、5.8、5.9（通信がないときの書き込み）、8.6 |
| NFR-ENV-01、02 | 12章 |
| NFR-DEV-01 | リポジトリ全体（GitHub） |

---

## 12. 環境の確認結果（NFR-ENV-01、02）

2026-12-06 に、ゆきさんの Mac で調べた。

| 項目 | 結果 | 判断 |
|---|---|---|
| Flutter | 3.47.7（stable） | 使える |
| Xcode | 26.6 | 最新の Firebase Apple SDK が求める 26.2 以上を満たしている |
| FlutterFire の iOS 最低バージョン | 調べた情報では 15 未満（古い資料のため、公式ページで再確認が必要） | iOS 15 以上（基本設計 Q6）で足りる見込み。環境構築のときに確かめる |
| Java / PlantUML | OpenJDK 27 と Graphviz は Homebrew で、PlantUML は VS Code の拡張に入っている。ただし `java` と `plantuml` は `PATH` に入っていない | 図の変換に使える（9章のコマンド）。D9 は対応不要 |
| Node.js | v24.14.0 | 集計 API の開発に使える |

---

## 13. 決定事項（【要確認】D1〜D12）

D1 と D9 はゆきさんが個別に回答。D2〜D8、D10 は「おすすめで任せる」と決めた（2026-12-06）。D11、D12 は v0.3 の見直しで見つかった点で、これも「任せる」と決めた（2026-12-06）。下の「決定」は、すべておすすめと同じ。

| # | 確認事項 | 決定 | 理由 |
|---|---|---|---|
| D1 | 状態管理のライブラリ | **決定: Riverpod** | 3層の分け方と合い、テストでモックにしやすい |
| D2 | 円グラフのライブラリ | **決定: `fl_chart`** | 円グラフが標準でできて、実績が多い |
| D3 | 画面遷移 | **決定: 標準の Navigator** | 画面が6つだけ。`go_router` は大げさ |
| D4 | パスワードの条件 | **決定: 6文字以上だけ**（Firebase の既定） | 練習用の個人アプリ。条件を増やすと、テストと文言が増える |
| D5 | カテゴリの初期状態 | **決定: 未選択** | 「必須項目が空」のテストができる。うっかり食費で保存することも防げる |
| D6 | API のエラー本文の形 | **決定: `{"error": {"code", "message"}}`** | よくある形で、コードで分岐しやすい |
| D7 | ID トークン検証のライブラリ | **決定: `jose`** | Workers で動き、公開鍵のキャッシュも任せられる |
| D8 | 設定の渡し方 | **決定: アプリは `--dart-define`、API は `wrangler.toml` の `[vars]`** | 秘密でない値を、コードに直接書かないため |
| D9 | PlantUML を手元で動かせるように、Java と PlantUML を入れてよいか | **解決済み（入れる必要なし）** | ゆきさんの Mac に、すでに入っていた（VS Code の拡張、Homebrew の OpenJDK と Graphviz）。環境は変えていない |
| D10 | 一覧の更新方式 | **決定: Firestore のスナップショット（変更の自動通知）** | 保存・削除のあとに、取り直しの処理を書かなくてよい |
| D11 | 通信がないときの書き込み | **決定: サーバーの返事を待たずに完了とする**（5.9） | 待つと終わらず、時間切れにすると二重登録になる。要件定義の OUT-07 とも合う |
| D12 | Firebase の設定ファイル（API キー入り）をコミットするか | **決定: コミットしない**（2.4） | CLAUDE.md の「API キーはコミットしない」に従う。作り直す手順を README に書く |

## 14. 持ち越し・次の工程で決めること
- 環境構築（Flutter プロジェクト作成、Firebase 設定、Workers 設定）は、実装の工程で行う
- パッケージのバージョンは、環境構築のときに決める
- 画面の色・文字の大きさなど、見た目の細かい仕様は、実装の中で決める（要件にない）
- テストケースは `docs/04_test/` で書く
- README に、Firebase の設定ファイルを作り直す手順を書く（2.4）。環境構築のときに行う

## 15. 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v0.1 | 2026-12-06 | たたき台作成。PlantUML の図（クラス図2、シーケンス図2）を追加 |
| v0.1 | 2026-12-06 | D1（状態管理は Riverpod）を決定、D9（PlantUML）を解決済みに。図を変換して文法チェックを実施。`class_app.puml` の要件メモをクラスの中に移動。D2〜D8、D10 は未回答 |
| v0.2 | 2026-12-06 | D2〜D8、D10 をおすすめどおりに決定し、13章を「決定事項」に変更。状態を「レビュー待ち」に変更。設計の中身は v0.1 から変わっていない |
| v0.3 | 2026-12-06 | 見直しの指摘を反映。通信がないときの書き込みを「返事を待たない」に変更（5.5、5.9、D11）。Firebase の設定ファイルをコミットしないと決定（2.4、D12）。集計タブを選ぶたびに取り直す（5.6）。uid と状態の関係を追加（5.8）。トークン検証の確認項目に `iat`、`auth_time` を追加し、公開鍵を引数で渡す形に変更（8.2）。メモの数え方の注意、日付選択の範囲、`Expense.isPending` を追加。図3つ（`class_app`、`class_api`、`seq_expense_create`）を更新。影響する工程: 実装と単体テスト（10章にテスト対象を追加） |
