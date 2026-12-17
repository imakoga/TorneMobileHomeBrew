# 再生機能廃止の作業記録

## 対象と背景

- 基点: `6b16dae`
- DTCP-IP の認証情報が実質入手できないため、録画一覧・予約・番組表を残して録画再生とライブ再生を廃止し、配布物の容量を削減する。

## 今回の変更

- TV視聴タブと番組表・検索結果からの視聴導線を外した。
- 録画詳細の再生・画質選択と、一括操作の連続再生を外した。録画一覧、削除、保護は残した。
- 設定画面から再生、実況、資格情報の設定を外した。OS保管庫内の既存資格情報や保存済みの設定は削除しない。
- 起動タブの保存先を `start_tab_without_live` に分け、旧設定値を読み取るとき、旧TV視聴はホーム、それ以外は同じ画面に対応させる。旧値は削除しない。
- 再生・ライブの画面を削除し、機器サービスの組み立てから再生エンジンとライブの一覧取得を外した。設定画面の再生専用診断スイッチを外し、アプリのライフサイクルログは UI カテゴリに移した。
- `media_kit` 系、ファイル選択、OS保管庫プラグインを依存関係から外した。既存の保管庫データに対する削除操作は行わない。
- Linux の動画ライブラリ取得・同梱と macOS の動画フレームワーク必須チェックをビルドスクリプトから外した。README と画面内の取り込み履歴表示を更新した。
- 再生画面からのみ使っていた操作ポリシー類とその専用テストを削除した。起動時に再生向け Android SDK バージョンを取得する処理も削除した。
- Android の資格情報ファイル検索と `READ_EXTERNAL_STORAGE` 権限を削除した。ログ保存に必要な書き込み権限と通知権限、および既存の OS 保管庫内のデータは変更しない。
- 検証ビルドごとにビルド番号を 76 から 77、78、79、80、81 に進め、バージョン 1.6.0 は変更していない。

## 検証

- `flutter analyze --no-pub`: 問題なし（起動タブの復元ガード追加後にも実行）。
- `flutter test --no-pub test\start_tab_test.dart test\epg_test.dart test\epg_search_test.dart test\epg_reserved_test.dart test\title_bulk_delete_test.dart test\titles_two_pane_test.dart`: 112件成功（起動タブの復元ガード変更前に実行）。
- `flutter test --no-pub --reporter compact test\start_tab_test.dart`: 8件成功（起動タブの復元ガード追加後）。
- `flutter test --no-pub --reporter expanded test\ui_test.dart`: 39件成功、9件失敗。失敗はいずれも廃止した再生・TV視聴の画面操作を期待する既存テスト。対応するテストの整理は未完了。
- 上記の9件は旧仕様テストの整理後、対象テストを再実行して解消した。
- `flutter test --no-pub --reporter expanded` の全テストは 1236 件成功、5 件スキップ、旧再生のシークテスト1件が20秒でタイムアウト。Androidビルドと並行していた。因果関係は未確定だが、同じ失敗テストの単独再実行は6秒で成功した。これは機器サービスの再生経路を外す前の結果。
- 再生経路を外した後、録画一覧・削除・保護、番組表・予約、起動タブ、設定、保存データの移行など14ファイルの対象テストは200件成功。追加のライフサイクルログ・バージョン整合・サムネイル等の対象テストは21件成功。`flutter analyze --no-pub` は問題なし。
- Android の標準 release APK はビルド77・78でビルド成功。既存APKは 108,842,813 bytes (103.80 MiB)、ビルド77は 61,603,124 bytes (58.75 MiB)、ビルド78は 60,653,667 bytes (57.84 MiB)。ビルド78で 45.96 MiB 減少し、APK 内に libmpv と media_kit のライブラリがないことを確認した。ビルド77と78は検証途中のコードであり、最終版ではない。
- ビルド79時点で `flutter analyze --no-pub` は問題なし。`flutter build apk --release --flavor standard --no-pub` によりビルド79が成功し、60,653,667 bytes (57.84 MiB) と確認。既存APKとの差は 48,189,146 bytes (45.96 MiB)。APK の ZIP エントリに `libmpv`、`mediakit`、`media_kit` を含む名前はなかった。容量は同一の標準 flavor・複数 ABI 同梱 APK の比較であり、端末へのインストール容量や iOS の容量ではない。
- `apksigner verify --print-certs` でビルド79は Android Debug 証明書による署名と確認。`aapt dump badging` でアプリ ID `com.markun.tmhb`、versionName `1.6.0`、versionCode `79` を確認。配布用署名版からの上書き更新には使用できない。APK は `~/Downloads/TorneMobileHomeBrew-1.6.0-build79-debug-signed.apk` にコピーし、コピー前後の SHA-256 を照合した。ユーザーデータ保護のため、上書きできない場合も既存アプリのアンインストールを前提にしない。
- コード整理直前の `flutter test --no-pub --reporter expanded` は 1215 件成功、5 件スキップ。旧シークテストも含め全体で成功した。
- 再生専用コードの整理後、ビルド81の状態で `flutter test --no-pub --reporter expanded` は 1032 件成功、5 件スキップ。録画一覧・予約・番組表・旧データ移行のテストを含む。件数の減少は削除した再生専用テストによる。
- `flutter build windows --release --no-pub` で Windows 版ビルド80は成功。起動や実機での機能確認はしていない。既存のアプリデータを不用意に操作しないため、完成したアプリをこの開発機で起動していない。
- `flutter build apk --release --flavor standard --no-pub` でビルド81は成功。`aapt` と `apksigner` により ID `com.markun.tmhb`、バージョン `1.6.0`、ビルド番号81、Android Debug 署名を確認した。`READ_EXTERNAL_STORAGE` はパッケージに含まれず、ログ書き出し用の `WRITE_EXTERNAL_STORAGE`（API 28 以下）と `POST_NOTIFICATIONS` は残る。
- ビルド81は 60,653,643 bytes (57.84 MiB)、従来 APK より 48,189,170 bytes (45.96 MiB) 小さい。ZIP 内に `libmpv`、`mediakit`、`media_kit` を含むエントリはない。`~/Downloads/TorneMobileHomeBrew-1.6.0-build81-debug-signed.apk` にコピーし、元ファイルと SHA-256 が一致することを確認した。配布用署名版への上書き更新はできない。
- 実機確認、IPA と macOS・Linux 版のビルド・容量測定は未実施。

## 未完了

- DTCP-IP の旧実装・専用テスト、再生設定ウィジェットやプロバイダーなど未使用コードはリポジトリ内に残る。アプリ画面・再生サービスからの接続は外したが、完全なソース整理は未完了。`KeyValueSrmStore` と旧データの移行は保存データ保全のため残す。`pointycastle` は録画サムネイルの解析でも使うため削除しない。
- `flutter devices` では Android / iOS 端末は検出されなかった。録画一覧・予約・番組表の実機確認、配布用署名 APK、iOS・macOS・Linux のビルド検証が残る。実機における既存の OS 保管庫データの保持状態と Android ログ書き出しも未確認。

## 利用者向け更新情報

- 基点 `643dda7` の後、README に開発版の更新情報を追記。再生・関連設定の廃止、維持する録画管理・予約機能、既存データの自動削除を行わない方針を案内した。
- v1.6.0 のリリース版には適用されていない開発中の変更であることと、実機確認が未完了であることを明記した。
- 文書のみの変更のためビルド・テストは実行しない。実機確認は引き続き未実施。
