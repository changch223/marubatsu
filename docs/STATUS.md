# プロジェクト現況 — Max Hard マルバツ

最終更新: 2026-12-25

## ステータス
- **公開中: v1.0（ビルド2）**
- **審査待ち: v2.1（ビルド3）**。2026-12-25 16:59 にランキング2件と一緒に提出（App Store Connect のアプリID 6770073535）。承認されると自動で公開される。
- 仕様: `specs/002-next-gen/spec.md`、ストア文と提出チェックリスト: `store/release_2.1.md`

## 2.1 の要点
- 連勝の塔（1勝ごとに 4×4→10×10、7勝で制覇）、封印、今日の一局、体験問題、日英、iPad
- AdMob（非パーソナライズのみ、ATTなし）、Game Center ランキング2件
- 今日の一局は日本時間の0時に切り替わる。Game Center の区切りと必ずそろえること。

## 未確認
- 実機での動作（AI の思考時間、Apple Intelligence のひとこと、実際の広告表示）
- iOS 17 / 18 での動作

## 期限のある作業
- 中国本土での配信を続けるなら、2027-01-31 までにセキュリティ評価と AIGC の申告が必要（App Store Connect「アプリのコンプライアンス」）。

## テスト
```bash
xcodebuild test -project marubatsu.xcodeproj -scheme marubatsu \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max'
```
シミュレータがタッチを取り消し、UIテストが時間切れになることがある。ボタン1つだけの比較用画面（同じアプリ内。広告・Game Center・ホーム画面の処理は動いていない）でも8回中1回起きたので、画面側のコードは原因ではなさそう。根本原因は未特定。UIテストでは広告と Game Center を止めているため、両方が動く状態でのタップは実機で確かめること。録画（結果バンドルの添付）でボタンが反応したかを確かめること。

## 注意
- `marubatsu.xcodeproj/project.pbxproj` は Debug=Google のテスト広告ID、Release=本番ID。入れ替えないこと。
