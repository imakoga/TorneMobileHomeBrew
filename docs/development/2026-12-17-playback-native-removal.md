# 再生用ネイティブ通信の整理

## 対象と背景

- 基点: `48042e9`、作業ブランチ `feature/remove-playback`。
- 再生画面と再生サービスの接続は既に廃止済みだが、起動時に各 OS の DTCP-IP AKE ソケットチャンネルが登録され、Android では再生専用の JNI / AES ライブラリも APK に含まれていた。
- 録画一覧、予約、番組表、録画サムネイルと既存データの移行は維持する。資格情報や保存済み設定の削除操作は行わない。

## 変更

- Android、iOS、macOS、Linux、Windows の AKE ソケット登録と実装、未使用の Dart 側接続処理を削除した。Windows では専用の Winsock リンクも除去し、別機能のウィンドウ制御は維持した。
- Android の再生専用 `libtmhb_fcntl.so` のビルドと JNI keep ルールを削除した。従来の標準最適化 ProGuard 設定は維持した。
- 再生専用接続テストを削除し、診断ログと資格情報漏出の検査は残した。旧 DTCP の Dart 実装とホスト向け AES テスト用 C ソースは残り、アプリにはネイティブ再生ライブラリを含めない。
- 録画サムネイルの復号は別の `pointycastle` 実装を使うため、変更していない。`KeyValueSrmStore` と旧データの安全な移行も維持した。
- バージョン 1.6.0 は維持し、ビルド番号を Windows 版の 82、Android 版の 83 に更新した。

## 検証

- `flutter analyze --no-pub`: 問題なし。
- `flutter test --no-pub --reporter expanded test\debug_log_test.dart test\kv_migration_test.dart test\thumbnail_test.dart test\providers_test.dart`: 35件成功。診断ログ、実ファイルを使う旧設定・SRM の移行、録画サムネイルとサービス構成を確認した。
- `flutter test --no-pub --reporter expanded`: 1031件成功、5件スキップ。削除した再生専用接続テスト1件を除き、前回の全テストを実行した。
- `flutter build windows --release --no-pub`: ビルド82成功。アプリの起動および実際の nasne 操作は未確認。
- `flutter build apk --release --flavor standard --no-pub`: ビルド83成功。`aapt` と `apksigner` で `com.markun.tmhb`、バージョン `1.6.0`、ビルド83、Android Debug 署名を確認した。
- ビルド83 APK は 60,610,592 bytes (57.80 MiB)。ビルド81の 60,653,643 bytes から 43,051 bytes 減少。ZIP 内に `libtmhb_fcntl`、`libmpv`、`mediakit`、`media_kit` を含むエントリがないことを確認した。インストール後の容量は未測定。
- `~/Downloads/TorneMobileHomeBrew-1.6.0-build83-debug-signed.apk` にコピーし、コピー前後の SHA-256 を照合した。デバッグ署名版は配布用署名版に上書きインストールできないため、既存アプリのアンインストールを前提にしない。

## 未確認・次の作業

- Android・iOS 実機による録画一覧、番組表、予約、ログ書き出し、既存の OS 保管庫の保持状態は未確認。iOS・macOS・Linux はこの Windows 環境ではビルドしていない。
- 旧 DTCP 実装、再生設定ウィジェットやプロバイダーなどは残る。録画機能と保存データの移行との依存関係を維持しつつ、引き続き整理する。
