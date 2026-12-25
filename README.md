# Max Hard マルバツ

重ねて奪い、2ラインそろえて勝つマルバツ（iOS / SwiftUI）。

- ルールと仕様: [`specs/002-next-gen/spec.md`](specs/002-next-gen/spec.md)（v2.1）。元のルールは [`specs/001-marubatsu-endless-rematch/spec.md`](specs/001-marubatsu-endless-rematch/spec.md)
- ストア記入文と提出前の確認: [`store/release_2.1.md`](store/release_2.1.md)
- プライバシー: [`PRIVACY.md`](PRIVACY.md)

## 構成

| 場所 | 内容 |
|---|---|
| `marubatsu/Models` | UI に依存しないルール、探索 AI、相手、今日の一局、記録 |
| `marubatsu/ViewModels` | 1局の進行 |
| `marubatsu/Views` | ホーム、対局、結果、体験問題、設定 |
| `marubatsu/Services` | 音と振動、広告、Game Center、対局後のひとこと |
| `Config/Info.plist` | AdMob と SKAdNetwork の設定 |

依存は Google Mobile Ads SDK だけ（Swift Package Manager）。iOS 17 以上、Xcode 26 系。

AdMob の ID はターゲットのビルド設定 `ADMOB_APP_ID` / `ADMOB_BANNER_ID` / `ADMOB_INTERSTITIAL_ID`。Debug は Google のテスト用 ID、Release は本番 ID。空のときは広告なしで動く。

## テスト

```bash
xcodebuild test -project marubatsu.xcodeproj -scheme marubatsu \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

UI テストは `-uitest` で記録をまっさらにして起動する。`-floor 4` で途中の階から始められる（Debug のみ）。
