# CLAUDE.md

TI-58C / TI-59 と操作互換の電卓エミュレータ（macOS ネイティブ、Swift / SwiftUI）。

## コマンド

```bash
swift build                    # ビルド
swift test                     # 全テスト（コミット前に必ず通す）
bash scripts/build-app.sh      # build/ に .app を作る
swift scripts/make-icon.swift  # アイコンを描き直す
python3 scripts/make-review.py # レビューガイドを作り直す（Sources を変えたら必ず）
```

## 構成

- `Sources/CalcCore/`：計算エンジン。UI に依存しない。数値、キー処理、プログラム実行、カード、ライブラリモジュール
- `Sources/CalcApp/`：SwiftUI の画面。CalcCore の状態を表示し、キーを渡すだけにする
- `Tests/CalcCoreTests/`：エンジンのテスト
- `Tests/CalcAppTests/`：保存、カード、印字など AppState のテスト
- `.github/workflows/test.yml`：`main` へのプッシュと PR でテストとビルドを行う
- `Resources/`：アイコン
- `docs/`：仕様・設計・ライブラリ・検証記録・使い方

## 規則

- ライブラリを変えたら README の一覧と `docs/03-ライブラリ.md` も直す
- 版を上げるときは `scripts/build-app.sh` の番号と `CHANGELOG.md` を直し、`main` で CI が通ってからタグ `v<番号>` を付ける
- インデントは4スペース。コメントと文書は日本語
- 外部パッケージは使わない
- 実機の挙動を決めるときは `docs/01-仕様.md` に根拠（資料名とページ）を書く。確認できない挙動は「未確認」と書く
- TI の ROM ダンプ、マニュアルのプログラムリスト、ロゴ、カードやモジュールの図柄はリポジトリに入れない。ライブラリは操作だけを合わせ、プログラムは自作する
