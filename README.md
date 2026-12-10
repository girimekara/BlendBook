# BlendBook: Smoothie Recipes

スムージーレシピアプリ。放置された Daily Blends Recipes（最終更新2020年）の実測された不満5点だけを直した改善版。
仕様書: `~/workspace/research_notes/app-clone-candidates/blendbook-spec.md`
名称・UI・文言・レシピはすべてオリジナル（Apple Guideline 4.3 回避、著作権対応）。

## 直した不満（元アプリのUSレビュー実測）

1. **現行 iPhone で全く動かない** → レシピ100件を JSON でアプリに同梱し、外部コンテンツ・外部リンク・ネットワークに一切依存しない完全オフライン型にした。コード内にネットワーク呼び出しは存在しない。
2. **材料バーが機能しない（選んでも「レシピなし」）** → 固定65語ボキャブラリから材料をタップ選択し、使えるレシピを「不足材料の少ない順」に抽出するローカル逆引き検索を実装。不足材料も各レシピに表示する。
3. **買い物リストが累積・分類されない** → レシピ詳細から材料を一括追加すると、同じ材料は合算（同一分量は ×n 表示）され、食品カテゴリ別（果物／野菜・葉物／乳製品・豆腐／液体／乾物／スパイス／冷凍）に整理される。購入済みチェック付き。
4. **レシピにメモを残せない** → レシピごとのメモ欄をローカル保存（UserDefaults＋JSON）。
5. **栄養情報がない** → 全レシピに1杯あたりの概算栄養成分（kcal・タンパク質・食物繊維・ビタミンC）を同梱し、詳細画面に表示（Pro）。

- iOS 17+ / iPhone / SwiftUI / サーバ不要・完全ローカル
- レシピは自作オリジナル100件（グリーン25／フルーツ25／プロテイン・朝食20／デトックス・野菜15／デザート15）。英日名・材料（US単位＋メートル法併記の分量文字列）・手順（英日）・栄養概算・タグ・季節つき
- 無料ダウンロード + 買い切り（非消耗型）Proアンロック $4.99（StoreKit 2）。サブスクなし
- 英語/日本語ローカライズ（Localizable.xcstrings、RegisterSafe／TipMate と同方式。レシピ本文もデータ側で英日両対応）

## プロジェクト構成

```
BlendBook/
├── BlendBook.xcodeproj/           # Xcode 16形式（フォルダ同期グループ使用）
├── BlendBook.storekit             # StoreKitローカルテスト用商品定義（Pro $4.99）
├── BlendBook/                     # アプリ本体（同期グループ配下は自動でターゲットに入る）
│   ├── BlendBookApp.swift         # @main、StoreManager / RecipeStore / UserDataStore を環境に注入
│   ├── ContentView.swift          # 4タブ（レシピ／材料から探す／買い物リスト／Pro）、共通レシピ行
│   ├── Models.swift               # Recipe等のCodableモデル、カテゴリ定義、材料→買い物カテゴリ対応表（65語）
│   ├── RecipeStore.swift          # 同梱 recipes.json の読み込みと逆引き検索ロジック
│   ├── RecipeListView.swift       # カテゴリ別ブラウズ＋名前検索＋お気に入り絞り込み
│   ├── RecipeDetailView.swift     # 材料・手順・栄養（Pro）・メモ・買い物リスト追加
│   ├── IngredientSearchView.swift # 材料逆引き検索（チップ選択→不足材料つき結果）
│   ├── ShoppingListView.swift     # カテゴリ別グループ、購入済みチェック、合算表示
│   ├── UserDataStore.swift        # お気に入り・メモ・買い物リストのローカル保存
│   ├── StoreManager.swift         # StoreKit 2 購入/復元/権利確認、無料/Pro制限（UnlockLimits）
│   ├── PaywallView.swift          # Pro案内・購入画面（タブ表示とシート表示の両対応）
│   ├── recipes.json               # 自作オリジナル100件（出典: research_notes の blendbook-recipes.json）
│   ├── Localizable.xcstrings      # en/ja 文字列カタログ（71キー）
│   └── Assets.xcassets            # AppIcon（仮：緑地にスムージーグラス）、AccentColor
└── codemagic.yaml                 # Codemagic ビルドチェック（TipMate と同方式）
```

## 無料 / Pro の線引き（実装済み）

| 項目 | 無料 | Pro（$4.99買い切り） |
|---|---|---|
| レシピ | 無料枠30件 | 全100件（Pro枠70件が開く） |
| 材料逆引き検索 | 可（Pro レシピは結果に出るがロック表示） | 可 |
| 買い物リスト（合算・カテゴリ別） | 可 | 可 |
| お気に入り | 可 | 可 |
| 栄養表示 | 不可（ペイウォール） | 全レシピ表示 |
| レシピメモ | 3レシピまで | 無制限 |

## 仕様の解釈メモ

- 仕様書の「アンロックでメモ無制限」に対する無料側の上限として、メモは3レシピまでとした（RegisterSafe／TipMate の無料制限の付け方に合わせた解釈）。
- 逆引き検索は無料機能のため全100件を検索対象にし、Pro レシピはロックアイコン付きで表示、タップでペイウォールを出す形にした。
- 買い物リストの「カテゴリ別」は食品カテゴリ（売り場分類）。65語ボキャブラリ全語に対応表を用意し、未分類に落ちる材料がないことを検証済み。
- 買い物リストの合算は「同じ材料・同じ分量文字列」の合算（×n）。単位の異なる分量は行を分けて保持する（誤った数値合算をしないため）。

## Macで開いてビルドする手順

1. このフォルダをMacにコピーし、`BlendBook.xcodeproj` を Xcode 16 以降で開く。
2. ターゲット BlendBook の Signing & Capabilities で自分の開発チームを選択する
   （Bundle ID `com.blendbook.app` は必要に応じて変更）。
3. StoreKitテスト: スキーム編集 > Run > Options > StoreKit Configuration で
   `BlendBook.storekit` を選択すると、実課金なしで購入フローを確認できる。
4. iPhone（iOS 17+）シミュレータまたは実機で実行する。

## 未検証事項（重要）

- **この開発環境はLinuxで Xcode / Swift が無いため、コンパイル確認は一切できていません。**
  ファイル構成・pbxprojの参照整合性・JSON妥当性・括弧バランス・ローカライズキーの網羅・
  材料カテゴリ対応表の全語カバー・逆引きロジックのデータ検証のみ実施済み。
  初回ビルド（Codemagic）で型エラー等が出る可能性があります。

## 未完成 / 残タスク

- [ ] GitHub リポジトリ作成と push、Codemagic 登録（本人の手順。RegisterSafe／TipMate と同じ流れ）
- [ ] Codemagic での初回ビルドとエラー修正、実機確認
- [ ] App Store Connect に Pro 商品（`com.blendbook.pro.unlock`、非消耗型、$4.99）を登録
- [ ] AppIcon の正式デザイン（現在は仮イラスト）
- [ ] アプリ名 BlendBook の正式決定（仮名）
- [ ] App Store 用のプライバシーポリシー、スクリーンショット、説明文
