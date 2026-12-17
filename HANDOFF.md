# HANDOFF — healthkit_medications

iOS 26 の HealthKit Medications（`HKUserAnnotatedMedication` / `HKMedicationDoseEvent`）を
Flutter から**読むだけ**の plugin。書き込みはしない。issue: mizou-co-jp/tasks#467。
GitHub: mizou-co-jp/healthkit_medications（**private**）。作業枝 `dev`。fvm 3.47.1（`.fvmrc`）。版 0.1.0。
**pub.dev には未公開。タグも未作成。**

## 状態（2026-12-17）
- 公開 API: `HealthKitMedications` の 4 つ — `availability()` / `requestAuthorization()` /
  `getMedications({isArchived, hasSchedule, limit})` / `getDoseEvents({start, end, medicationIds, statuses, limit})`。
- `flutter analyze --fatal-infos` 0 件、`flutter test` 6 件通過、`flutter pub publish --dry-run` 警告 0（41 KB）。
- **pana 160/160**（pana 0.23.19）。ただし pubspec の項で「repository / issue_tracker の URL に届かない」と
  注意が出ている（private なので当然。減点は無し）。public にすれば消える。

## 設計の判断
- **API 名は Xcode 27.1 の SDK のヘッダーと swiftinterface で実在を確かめてから書いた**
  （HKMedicationConcept.h / HKMedicationDoseEvent.h / HKUserAnnotatedMedication.h /
  HKUserAnnotatedMedicationQuery.h / HKQuery.h / HKHealthStore.h）。
- 許可は `requestPerObjectReadAuthorization(for: .userAnnotatedMedicationType(), predicate: nil)`。
  WWDC25「Meet the HealthKit Medications API」（session 321）で、薬を許可すると**その服薬記録も読める**
  （服薬記録だけの別の許可は無い）と説明されている。
- **使えないときは例外にしない**: 戻り値に `availability` を必ず入れる
  （`available` / `unsupportedPlatform` / `unsupportedOsVersion` / `healthDataUnavailable`）。
  iOS 以外は MethodChannel の `MissingPluginException` を Dart 側で受けて `unsupportedPlatform` にする（`dart:io` を使わないので web でも落ちない）。
- **plugin の最低 iOS は 15.0**（SPM・podspec とも）。薬の API は `#available(iOS 26.0, *)` の内側だけで使う。
  speech_analyzer は 26.0 だが、こちらは「iOS 26 未満で使えないと分かる結果を返す」ため下げてある。
- `NSHealthShareUsageDescription` が無いと HealthKit が ObjC 例外（Swift では捕まえられない）で落とすので、
  許可を求める前に Info.plist を見て `missingUsageDescription` を投げる。
- `HKHealthConceptIdentifier` には公開の文字列表現が無い（`domain` しか公開されていない）ため、
  `NSKeyedArchiver`（secure coding）の base64 を不透明な id として Dart に渡し、絞り込みのときに戻す。
  薬の `id` と服薬記録の `medicationId` は同じ値になる前提（**実データでの一致は未確認**。下記）。
- 服薬記録は `HKSampleQuery`＋`predicateForSamples(start:end:options: .strictStartDate)`、新しい順。
  状態の絞り込みは集合版の述語が Swift では非公開（NS_REFINED_FOR_SWIFT）なので単独版を OR で束ねた。

## 確かめたこと
- example を iOS 27.0 シミュレータ（iPhone 17 Pro、確認用に作って最後に削除）でビルド・起動。
  `availability: available`、薬 0 件・記録 0 件を表示。
- 許可を求めると**システムの「服薬へのアクセス」シートが出る**ことを画面で確認
  （「“ヘルスケア”に保存された一致する服薬はありません」）。
- SPM で組み込まれ、シミュレータ用の擬似 entitlement に `com.apple.developer.healthkit` が入ることを確認。
- 作ったばかりの台で最初に起動したときだけ、最初の呼び出しが返らず画面が「…」のまま止まった
  （2 回目以降の起動では即座に返る）。ヘルスケアの常駐側の立ち上がり待ちと見ている。

## 確かめていないこと
- **薬が 1 件以上ある状態での一覧・服薬記録の表示**。シミュレータのヘルスケアに薬を登録するには
  画面操作が要るが、このセッションではシミュレータの操作の許可が無く登録できなかった
  （HealthKit には薬を書き込む API が無いので、コードで用意することもできない）。
  → 実機（またはシミュレータのヘルスケア App で薬を登録）で、薬の名前・服薬記録・`id` の一致を確認する。
- iOS 15〜25 の実機・シミュレータでの `unsupportedOsVersion`（コード上の分岐のみ）。
- CI（`.github/workflows/ci.yml`）は push で回るが、private リポジトリなので macOS の実行は有料枠を使う。

## 残作業
1. 実データでの確認（上記）。
2. `/code-review`（親が回す）。
3. 公開する回に: リポジトリを public にする → pub.dev に初回だけ手元で `dart pub publish`
   → 発行元を mizou.co.jp に移す → pub.dev の Admin で自動公開（タグ `v{{version}}`）を有効にする。
   以後は version を上げて `v<版>` タグを push すれば公開される（speech_analyzer と同じ）。

## 2026-12-17 親のコードレビューで直したこと
- 薬の id：NSKeyedArchiver のバイト列が同じ値で一致する保証が無いので、iOS 側で一度送った識別子を覚え、`isEqual` が真なら同じ文字列を返すようにした（`ConceptId`）。同じ起動の中では記録と薬が必ず結び付く。起動をまたいで同じ文字列になるかは実データで要確認
- example：起動時は「使えるか」だけ確かめ、読み込みは Allow か Reload を押してから（最初の呼び出しが返らないと Allow が押せず固まっていた）。想定外の例外も画面に出す
- `getMedications` / `getDoseEvents` の引数の誤りを、同期の throw ではなく失敗した Future で返す

## 2026-12-17 dev_mizou で TestFlight（枝 `devmizou-testflight`、tasks#467）
- example を Bundle ID `jp.co.mizou.devmizou`・表示名 dev_mizou で 1.0.3 (9) として入稿（この枝だけ。dev には入れない）。審査には出さない。実機で薬の名前・服薬記録・id の一致を確認する
- 入稿で `NSHealthUpdateUsageDescription` が無いと 90683 で落ちた。example に追加済み。**この部品を使うアプリも、書き込みを使わなくても entitlement がある限りこのキーが要る**（README に書くか要検討）
