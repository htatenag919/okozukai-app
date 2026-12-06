# okozukai-app のルール

## このプロジェクトについて
- 「おこづかい帳」スマホアプリ。会社で使っている Flutter の練習として、家で作っている
- V字モデルで進める: 要件定義 → 基本設計 → 詳細設計 → 実装 → 単体テスト → 結合テスト → 総合テスト
- 目的は「アプリを完成させること」より「工程を一通り自分で経験すること」

## やり取りのルール
- 日本語で答える。専門用語を使うときは、初めて出たときに短く説明する
- これは練習なので、頼まれていない作業を先回りして全部やらない
  - 書類はたたき台を出し、「【要確認】」を付けて私（ゆき）に決めてもらう
  - コードは、まず方針と手順を説明する。私が「書いて」と言ったときだけ全部書く
    - ただし実装工程の最初の実装（`app/` と `api/`）は、ゆきさんの許可済み。Claude が作り、ゆきさんがレビューする（「実装の進め方」を参照）
  - 私が書いたコードは、良い点と直す点を理由つきでレビューする
- 選択肢があるときは、おすすめを1つ選び、その理由を書く
- ファイルを消す、git の履歴を書き換える、外部サービスの設定を変える前は、必ず確認を取る

## 技術の前提（変えるときは相談する）
- アプリ: Flutter（`app/`）。対象は Android 8.0 以上と iOS シミュレータ（iPhone 実機は対象外）
- 認証: Firebase Authentication（メール/パスワードのみ）
- データ: Cloud Firestore。`users/{uid}/expenses/{id}` に {amount, category, date, memo}
- 集計API: Cloudflare Workers + Hono + TypeScript（`api/`）。`GET /summary?month=YYYY-MM`
- 完全無料・カード登録なしで作る。次のものは使わない
  - Firebase Blaze プラン、Cloud Functions、Cloud Storage、電話番号認証
- Firestore はテストモードにしない。最初から「本人のデータだけ読み書きできる」ルールにする
- API キーや秘密情報はコミットしない（`.gitignore` と環境変数で管理）

## フォルダ構成
```
okozukai-app/
├── CLAUDE.md                  このファイル
├── README.md                  概要と動かし方
├── docs/
│   ├── 01_requirements/       要件定義（requirements.md）
│   ├── 02_basic_design/       基本設計（basic_design.md、screen_list.html）
│   ├── 03_detailed_design/    詳細設計（detailed_design.md）
│   ├── implementation/        実装の計画（roadmap.html）
│   └── 04_test/               テスト仕様と結果
├── app/                       Flutter アプリ（パッケージ名 okozukai_app）
└── api/                       集計API
```

## 実装の進め方
- 役割分担: 最初の実装は Claude が作り、ゆきさんがレビューする。そのあとの細かい修正、バグ修正、新機能の追加は、ゆきさんが自分で行う
- 順番と PR の分け方は `docs/implementation/roadmap.html` に従う（Flutter の画面 → API → Firebase → 結合）
- PR は細かい単位にする。1つの PR は1つの目的だけにして、出したら止まり、マージを待つ
- 最初は、画面を「メモリ上の偽物のデータ」で動かす。本物の Firebase・API への入れ替えは、あとの PR で行う
- 外部サービスの設定（Firebase プロジェクトの作成、Cloudflare へのデプロイなど）は、実行前に必ず確認する

## 書類のルール
- 書類は Markdown で `docs/` に置く
- 要件には番号を付ける: 機能 `FR-分類-連番`、非機能 `NFR-分類-連番`、対象外 `OUT-連番`
- 設計・コード・テストは、どの要件番号に対応するかを書く（例: テストケースに「FR-EXP-01」）
- 書類を変えたら、末尾の変更履歴に1行追加する
- 確定した書類を変えるときは、どの工程に影響するかも書く

## コードのルール
- Flutter: `flutter analyze` で警告が出ない状態を保つ。フォーマットは `dart format`
- TypeScript: 型を省略しない（`any` は使わない）
- 単体テストは `app/test/` と `api/test/` に置く

## git のルール
- `main` に直接コミットしない。作業ごとにブランチを作り、プルリクエストでマージする
- ブランチ名: `docs/requirements`、`feature/expense-input` のように「種類/内容」
- コミットメッセージは日本語でよい。何をしたかが1行で分かるように書く
- 工程が終わったらタグを付ける（例: `v0.1-requirements`）

## マージのルール
- main に直接 push しない。必ず作業用ブランチを作って PR を出す
- PR を出したら止まり、ユーザーの承認なしにマージしない
- PR には変更内容と対応する要件番号（FR-EXP-01 など）を書く
