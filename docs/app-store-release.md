# App Store に配信するときの入力内容

App Store Connect で新しいバージョンを審査に出すときに入れる文面のひな形。
リリースのたびに「最新の入力内容」を書き換え、前のバージョンの「最新情報」は下の「これまでの最新情報」に移す。

TestFlight のテストメモは別のファイル（`TestFlight/WhatToTest.*.txt`）にある。

## 手順

### 1. 差分を洗い出す

前のバージョンを上げたコミット（`chore: バージョンを X.Y に上げる`）から、今回のバージョンの最終ビルドまでのマージを見る。

```bash
git log --oneline --first-parent <前のバージョンを上げたコミット>..<今回の最終ビルドのコミット>
```

- 今回のバージョンが締め切られたあとに `main` に入った PR は、次のバージョンに入る。バージョンを上げた PR（`chore: バージョンを … に上げる`）の説明に、どの PR が届いていないかが書いてある
- 開発中に出て、同じバージョンの中で直した不具合は、利用者には関係ないので載せない
- `chore:`、`docs:`、`ci:`、`test:` の PR や、TestFlight のテストメモの変更は載せない

### 2. 入力する項目

| 項目 | 文字数の上限 | 審査 | 書くこと |
|---|---|---|---|
| このバージョンの最新情報 | 4000 | 要 | 「新機能」と「改善・修正」に分けて、利用者から見た変化を書く |
| プロモーション用テキスト | 170 | 不要（いつでも変えられる） | そのバージョンの目玉を 1〜2 文で |
| 概要 | 4000 | 要（新しいバージョンを出すときだけ変えられる） | 機能が増えたら足す |
| サブタイトル | 30 | 要（新しいバージョンを出すときだけ変えられる） | 下の「見つけてもらうための設定」のとおり |
| キーワード | 100 | 要（新しいバージョンを出すときだけ変えられる） | 下の「見つけてもらうための設定」のとおり |
| App Review に関する情報のメモ | 4000 | — | 審査の人が新しい機能を確かめる手順 |
| Bluesky への告知（App Store Connect ではない） | 1 投稿 300 | — | 公開されたら bluepicca.bsky.social にスレッドで投稿する |

日本語と英語の両方を入れる。

### 3. あわせて見直すもの

- **App のプライバシー**：送るデータや保存するデータが増えたら答えを直す。プライバシーポリシー（[privacy-policy.html](privacy-policy.html)）も合わせて更新する
- **Info.plist・entitlements**：バックグラウンドモードや権限が増えたら、審査のメモに理由を書く

```bash
git diff <前のバージョンを上げたコミット> <今回の最終ビルドのコミット> --stat -- bskyapp/Info.plist bskyapp/bskyapp.entitlements
```

---

## 見つけてもらうための設定

1.2 を出して 1 週間で 5 ダウンロードだった（2026-12-09 時点）。アプリ名の「Bluepicca」からは何のアプリか伝わらず、
App Store で「Bluesky」と検索しても見つけてもらいにくい。誰に向けたアプリかを一言で示し、検索で引っかかる言葉を入れる。

### 誰に向けたアプリか

twicca や ShootingStar を使っていた人が、Bluesky でも同じ感覚で TL を読めること（[power-user-tl-roadmap.md](power-user-tl-roadmap.md)）。
機能の一覧ではなく、この一言を最初に見せる。

> **TL を止めずに読める、Bluesky クライアント**
> スワイプでいいね・リポスト、新着はリアルタイム、返信やメンションはプッシュ通知で届く。

ほかのクライアントとの違いとして前に出すもの：

1. **プッシュ通知**：Bluesky は公式アプリにしかプッシュを送らないので、非公式のクライアントでは届かないものが多い。Bluepicca は中継サーバーで届ける
2. **スワイプ操作**：左右それぞれに、いいね・リポスト・返信・ブックマーク・引用を割り当てられる。フルスワイプで確認なしに実行する
3. **リアルタイム更新と既読位置**：新着が来ても読んでいる位置は動かず、「N件の新着」で待つ

### サブタイトル（30 文字まで）

アプリ名の下に出る。検索の対象にもなる。

```
TLを止めずに読めるBlueskyクライアント
```

```
Fast-reading Bluesky client
```

### キーワード（100 文字まで、カンマ区切り）

- アプリ名とサブタイトルにある語（Bluepicca・Bluesky・クライアント・TL）は、ここに入れても効かないので入れない
- 他社の商標（Twitter・X・Threads など）は審査で落とされるので入れない
- カンマの後ろに空白を入れない（空白も 1 文字に数えられる）
- 日本の App Store は、日本語と英語（米国）のキーワードを両方とも検索に使う。英語のほうには日本語と重ならない語を入れる

日本語（75 文字）

```
ブルースカイ,ブルスコ,bsky,タイムライン,SNS,スワイプ,通知,ミュート,カスタムフィード,分散型,ATプロトコル,ツイ廃,新着,リアルタイム
```

英語（米国）

```
bsky,social,timeline,swipe,feed,mute,push,notifications,atproto,decentralized,reader,realtime
```

### プロモーション用テキスト（審査なしで今すぐ変えられる）

概要の上に出る。1.2 の告知文から、誰に向けたアプリかを示す文に差し替える。

```
TLを止めずに読めるBlueskyクライアント。スワイプでいいね・リポスト、新着はリアルタイム、返信やメンションはプッシュ通知で届きます。
```

```
A Bluesky client that keeps your timeline flowing. Swipe to like or repost, see new posts in real time, and get push notifications for replies and mentions.
```

### 概要の書き出し（次のバージョンで差し替える）

「もっと見る」を押す前に見えるのは最初の 3 行ほど。ここで誰に向けたアプリかと、ほかとの違いを言い切る。
2 行目以降の「■ タイムライン」からは 1.2 の概要のままでよい。

```
TLを止めずに読める、Blueskyクライアントです。
スワイプでいいね・リポスト。新着はリアルタイムで、読んでいる位置は動きません。
返信やメンションは、プッシュ通知で届きます。
```

```
A Bluesky client that keeps your timeline flowing.
Swipe to like or repost. New posts arrive in real time without moving where you are reading.
Replies and mentions reach you as push notifications.
```

### スクリーンショット

最初の 2 枚でほぼ決まる。1 枚に 1 つのことだけを、大きな見出しで見せる。
デモタイムライン（`-demoTimeline`、CLAUDE.md を参照）で撮ると、中身が毎回同じになり、他人の投稿も写らない。

| 順 | 見出し | 小見出し | 写すもの |
|---|---|---|---|
| 1 | スワイプで、いいね・リポスト | 左右の操作は自由に変えられる | TL のカードを右にスワイプしている途中（いいねのアイコンが見えている） |
| 2 | 通知は、プッシュで届く | 返信・メンション・引用を選んで | ロック画面に届いた「〇〇さんが返信しました」の通知 |
| 3 | 新着は、リアルタイムで | 読んでいる位置は動かない | TL の上に「N件の新着」が出ている画面 |
| 4 | 会話は、字下げでつながる | リポストが混ざっても切れない | 返信が字下げされて続いている TL |
| 5 | 見たくないものは、ミュートで | 期間と対象を選べて、Bluesky と同期 | 設定 → ミュートワードの画面 |
| 6 | プロフィールも、アプリで編集 | アイコン・ヘッダー・リンク | 設定のプロフィール編集カード |

英語の見出し：1. Swipe to like or repost / 2. Push notifications, delivered / 3. New posts in real time / 4. Threads stay connected / 5. Mute what you don't want to see / 6. Edit your profile in the app

- 2 枚目の通知は、デモタイムラインでは出ない。実際のアカウントで通知を受けて撮り、写っている名前や本文を差し替えるか隠す
- 必須のサイズは 6.9 インチ（iPhone 17 Pro Max など）。ほかのサイズは自動で縮められる

---

## 最新の入力内容（1.2）

1.1 を上げたコミット（`9afc6c3`、#135）から #160（`0108b1d`）までの内容。
#161（このアプリについて）と #162（スターターパック）は 1.2 が締め切られたあとに入ったので、1.3 に回る（#163 を参照）。

### このバージョンの最新情報

```
■ 新機能
・プッシュ通知：自分宛ての返信・メンション・引用などを通知します（設定 → 通知 で種類を選べます）
・ホームのリアルタイム更新：フォロー中の人の新しい投稿が届くと自動で更新します。読んでいる途中は「N件の新着」と表示します
・ホームのタイムラインを、引っ張って更新できるようになりました
・プロフィール編集：設定からアイコン・ヘッダー・名前・自己紹介・リンクを編集できます
・プロフィール画面を作り直しました。ポストの「返信なし／返信あり／メディア」の切り替えや、ミュート・ブロックのメニューを追加しました
・ユーザー検索：検索画面で「投稿／ユーザー」を切り替えられます。「@」から入力するとユーザーを探せます
・ミュートワード：対象（本文とタグ／タグのみ）と期間を選べるようになり、Bluesky のミュートワードと同期します。引用・リンクカード・画像の説明文、検索結果やプロフィールにも効きます
・言語フィルタ：設定 → タイムライン で、表示する言語を選べます
・タイムラインで続いている返信を字下げして表示します

■ 改善・修正
・画像を最大 2MB・長辺 4000px で投稿でき、画質が上がりました（縦横比も崩れません）
・スワイプでのリポストを、確認なしですぐ実行するようにしました
・タイムラインを更新すると、読んでいた位置が飛ぶ問題を直しました
・アプリを長く開いたままにすると、プロフィールなどが空になる問題を直しました
・リンク付きの投稿で、投稿ボタンを何度も押すと重複して投稿される問題を直しました
・長押しメニューからミュートできなかった問題を直しました
・写真ビューアのスワイプを滑らかにしました
・画面の幅が変わる端末で、画像と本文の表示が崩れる問題を直しました
```

```
New
- Push notifications for replies, mentions, quotes and more (Settings > Notifications)
- The home timeline updates in real time and shows "N new posts" while you are reading
- Pull to refresh on the home timeline
- Edit your profile from Settings: avatar, banner, name, bio and links
- Redesigned profile screen with Posts / Replies / Media filters and a menu to mute or block
- Search for users: switch between Posts and Users, or start with "@"
- Muted words can now have a scope and a duration, and sync with your Bluesky account. They also apply to quotes, link cards, image alt text, search results and profiles
- Language filter for timelines (Settings > Timeline)
- Reply chains in the timeline are shown with an indent

Improvements and fixes
- Images are posted at up to 2 MB and 4000 px, with better quality and the correct aspect ratio
- Swipe to repost now works right away, with no confirmation
- Fixed the timeline losing your reading position after a refresh
- Fixed profiles showing up empty after the app had been open for a long time
- Fixed duplicate posts when tapping Post more than once on a post with a link
- Fixed muting from the long-press menu
- Smoother swiping in the photo viewer
- Fixed layout issues on devices whose screen width changes
```

### プロモーション用テキスト

```
1.2 でプッシュ通知に対応しました。ホームのリアルタイム更新と引っ張って更新、プロフィールの編集、ユーザー検索も加わりました。
```

```
Version 1.2 adds push notifications, a real-time home timeline with pull to refresh, profile editing and user search.
```

### 概要

```
Bluepicca は、さっと読んで、すぐ反応できることを大事にした Bluesky クライアントです。

■ タイムライン
・ホーム、カスタムフィード、ハッシュタグのフィードをタブで切り替え
・ホームはリアルタイムで更新。読んでいる途中は「N件の新着」と表示し、表示中の位置は動きません
・更新しても、読んでいた位置に戻ります
・続いている返信は字下げして表示し、会話の流れを追えます
・表示する言語を選んで、タイムラインを絞り込めます

■ すばやい操作
・いいね、リポスト、返信、引用をスワイプで。左右のスワイプにどの操作を割り当てるかは自由に変えられます
・長押しで、ミュートやミュートワードの追加などのメニューを出せます
・押した瞬間に画面に反映され、通信を待ちません

■ 投稿
・投稿、返信、引用。画像は 4 枚まで添付できます（最大 2MB・長辺 4000px の高画質）
・リンクカードを自動で付けます
・下書きを保存できます

■ 通知
・自分宛ての返信、メンション、引用、いいね、リポスト、フォローをプッシュ通知で受け取れます
・通知する種類は自分で選べます。ミュートしている相手やミュートワードを含むものは通知しません

■ プロフィール
・設定から、アイコン、ヘッダー、名前、自己紹介、リンクを編集できます
・ポストは「返信なし／返信あり／メディア」で切り替えられます
・フォロー／フォロワーの一覧

■ 検索
・投稿、ハッシュタグ、ユーザーを検索できます。「#」や「@」から入力すると、すぐに切り替わります
・ブックマーク

■ 安心して使うために
・ミュートワード：対象（本文とタグ／タグのみ）と期間を選べ、Bluesky のミュートワードと同期します。引用、リンクカード、画像の説明文にも効きます
・ユーザーのミュート、ブロック、通報、コンテンツラベルの設定
・ログインにはアプリパスワードを使い、iOS のキーチェーンに保存します
・広告、アナリティクス、トラッキングは一切ありません
```

```
Bluepicca is a Bluesky client built for reading quickly and reacting fast.

Timeline
- Switch between your home timeline, custom feeds and hashtag feeds with tabs
- The home timeline updates in real time. While you read, new posts wait under "N new posts" and your position stays put
- Refreshing brings you back to where you were reading
- Reply chains are shown with an indent, so conversations are easy to follow
- Filter timelines by language

Quick actions
- Swipe to like, repost, reply or quote. You choose which action each swipe direction does
- Long-press a post for options such as muting a user or adding a muted word
- Actions show up instantly, without waiting for the network

Posting
- Post, reply and quote, with up to 4 images (up to 2 MB and 4000 px each, in high quality)
- Link cards are added automatically
- Save drafts

Notifications
- Get push notifications for replies, mentions, quotes, likes, reposts and follows
- Choose which kinds you want. Activity from muted users or containing muted words is never sent

Profiles
- Edit your avatar, banner, name, bio and links from Settings
- Filter a user's posts by Posts / Replies / Media
- See who you follow and who follows you

Search
- Search for posts, hashtags and users. Start with "#" or "@" to jump straight to the right search
- Bookmarks

Safety and privacy
- Muted words with a scope and a duration, synced with your Bluesky account. They also apply to quotes, link cards and image alt text
- Mute, block and report users, and set content label preferences
- Sign in with an app password, stored in the iOS Keychain
- No ads, no analytics, no tracking
```

### App Review に関する情報のメモ

```
プッシュ通知は 設定 → 通知 →「通知を受け取る」をオンにすると有効になります。自分の投稿への返信などが、開発者が運営する中継サーバーを通して届きます。デモ用アカウントは上記のとおりです。
Push notifications can be turned on in Settings > Notifications. Replies to your posts and similar activity are delivered through a relay server run by the developer.
```

### Bluesky への告知（bluepicca.bsky.social）

審査が通って公開されたら投稿する。1 投稿 300 文字までなので、3 つの投稿をスレッドにつなげる。
1 つ目に目玉の新機能と App Store のリンク、2 つ目にほかの変更、3 つ目に直した問題を書く。

```
Bluepicca 1.2 を公開しました🎉

主な新機能
・プッシュ通知（返信・メンション・引用など、通知する種類を選べます）
・ホームのリアルタイム更新（読んでいる途中は「N件の新着」で待ちます）
・ホームを引っ張って更新
・設定からプロフィールを編集
・ユーザー検索（「@」から入力）

https://apps.apple.com/jp/app/bluepicca/id6788329902
```

```
ほかの変更
・ミュートワードに対象と期間を設定でき、Bluesky のミュートワードと同期します
・プロフィール画面を作り直しました（返信なし／返信あり／メディアの切り替え）
・続いている返信を字下げして表示
・タイムラインの言語フィルタ
・画像を最大 2MB・長辺 4000px の高画質で投稿
```

```
直した問題
・更新すると読んでいた位置が飛ぶ
・長く開いたままにするとプロフィールが空になる
・リンク付きの投稿が重複して投稿される
・長押しメニューからミュートできない
ほか、細かな改善をしています
```

### 1.2 で見直したもの

- **App のプライバシー**：通知をオンにした人の端末トークン、DID、通知の種類、ミュートしたアカウントとミュートワードを通知サーバーに送って保存するようになった。答えの案は次のとおり
  - 識別子 → ユーザ ID（DID）：ユーザに関連付けられる／目的は「アプリの機能」／トラッキングには使わない
  - その他のユーザーコンテンツ（ミュートワード）：同じ答え
- **Info.plist**：バックグラウンド更新とリモート通知を追加した（通知の確認のため）

---

## これまでの最新情報

（1.3 を出すときに、上の 1.2 の「このバージョンの最新情報」をここに移す）
