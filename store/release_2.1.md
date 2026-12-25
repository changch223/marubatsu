# v2.1 リリース — App Store Connect 記入内容

## 日本語
- **名前**: Max Hard マルバツ
- **サブタイトル**: 奪って、封じて、盤が育つ頭脳戦
- **キーワード**: 三目並べ,まるばつ,〇×,五目並べ,連勝,頭脳戦,脳トレ,パズル,ボードゲーム,戦略,対戦,ひとり用,暇つぶし,毎日,ミニゲーム
- **プロモーション**: 7人の相手が待つ「連勝の塔」と、毎日ひとつの「今日の一局」が登場。×に重ねて奪い、2ラインそろえて勝とう。

**新機能**

遊び方を大きく作り直しました。
・連勝の塔：4×4の見習いから、10×10の Max Hard まで。勝つたびに盤が広がります
・封印：同じマスに重ねられる回数に上限ができ、必ず決着します
・今日の一局：毎日、全員が同じ盤面に挑戦。結果はネタバレなしで共有できます
・途中でやめても続きから
・Game Center のランキング、音と振動、iPad と英語に対応
・無料で続けるため、広告が入りました。対局中には出ません

**説明**

×の上に置けば、そのマスはあなたのもの。

Max Hard マルバツは、印を重ねて奪い合うマルバツです。縦・横・斜めのラインを同時に2本そろえたら勝ち。1本だけでは終わりません。

■ 連勝の塔
7人の相手が、7つの大きさの盤で待っています。勝つたびに盤は4×4から5×5、6×6へ。残った印を引き継いで次の相手に挑みます。てっぺんの10×10にいるのは、手加減なしの Max Hard。

■ 封印
重ねるたびにタイルが厚くなり、上限に達するともう誰も動かせません。最後に奪うのはどちらか。先を読んだ方が勝ちます。

■ 今日の一局
毎日ひとつ、全員が同じ盤面。何手で勝てるかを競えます。結果カードは打った手の種類だけなので、ネタバレせずに共有できます。

■ すぐ遊べる
・説明を読まなくても、4つの問題で遊び方がわかります
・対局は自動で保存。いつでも続きから
・通信がなくても遊べます
・Game Center のランキングに対応
・VoiceOver に対応

広告を表示します。対局中には表示しません。

## English
- **Name**: Max Hard Tic-Tac-Toe
- **Subtitle**: Stack, steal & seal the board
- **Keywords**: noughts,crosses,xo,strategy,board,puzzle,brain,daily,logic,offline,solo,ai,streak,connect,row,mini
- **Promotional text**: Seven rivals wait in the Tower, and one shared Daily board arrives every day. Stack on an X to steal it, and hold two lines to win.

**What's new**

The game has been rebuilt.
• The Tower: seven rivals, from a 4×4 Apprentice to the 10×10 Max Hard. The board grows with every win
• Sealing: squares lock after a few stacks, so every match ends
• Daily: one board a day, the same for everyone, with spoiler-free sharing
• Leave any time and continue later
• Game Center rankings, sound and haptics, iPad and English support
• Ads now keep the game free. They never appear during a match

**Description**

Place on top of an X, and that square is yours.

Max Hard Tic-Tac-Toe is a game of stacking and stealing. Hold two full lines at the same time to win. One is not enough.

THE TOWER
Seven rivals wait on seven board sizes. Every win grows the board, from 4×4 up to 10×10, and the marks left behind carry over to the next match. At the top is Max Hard, who shows no mercy.

SEALING
Tiles get thicker with each stack. At the limit they are sealed, and no one can change them. Who gets the last steal?

DAILY
One board a day, the same for everyone. How few moves do you need? The result card shows only the kinds of moves you made, so sharing spoils nothing.

EASY TO START
• Learn by playing four one-tap puzzles
• Matches save automatically
• Works without a connection
• Game Center rankings
• VoiceOver support

This app shows ads, never during a match.

## Game Center
| | 塔の到達階 | 今日の一局 |
|---|---|---|
| ID | `CHIA.marubatsu.tower` | `CHIA.marubatsu.daily` |
| 種類 | Classic、整数、高い順 | Recurring（毎日 0:00 JST、24時間）、整数、低い順 |
| 名前 | 連勝の塔 / The Tower | 今日の一局 / Daily |
| 範囲 | 1〜7 | 1〜75 |

## プライバシー（App のプライバシー欄）
AdMob が集めるもの。すべて「トラッキングには使わない」。
- おおよその位置情報、デバイスID、広告データ、製品の操作、クラッシュ、パフォーマンス、その他の診断
- 用途: サードパーティ広告、アナリティクス、App の機能（不正防止）

## URL
- マーケティング: https://changch223.github.io/ （ここの app-ads.txt で AdMob の照合が通る。github.com のままだと広告配信が制限される）
- サポート: https://github.com/changch223/marubatsu/issues
- プライバシー: https://github.com/changch223/marubatsu/blob/main/PRIVACY.md

## 審査メモ（Review notes）
Version 2.1 replaces the previous rules. No login is needed. Game Center is optional. Ads are served by Google AdMob, non-personalized only, with no tracking, so there is no ATT prompt. Banner: home screen, after the tutorial. Interstitial: only when leaving a result screen, from the 4th finished match. On devices with Apple Intelligence, the one-line comment after a match is written on device; otherwise a prepared line is shown.

## 提出前の確認
- [x] Release の `ADMOB_APP_ID` / `ADMOB_BANNER_ID` / `ADMOB_INTERSTITIAL_ID` に本番 ID
- [x] AdMob で GDPR メッセージを作成して公開
- [x] Game Center のランキング2件を作成し、バージョンに追加
- [x] `main` の PRIVACY.md が v2.1 になっている
- [ ] 実機で Apple Intelligence のひとことと AI の思考時間を確認
