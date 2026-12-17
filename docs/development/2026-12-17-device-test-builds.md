# Android・Windows 実機確認用ビルド

## 対象と背景

- 基点: `d2959e6`、作業ブランチ `feature/remove-playback`。利用者の実機確認用に Android と Windows の成果物を作成した。
- バージョン 1.6.0 は変更せず、ビルド規約に従い Windows を 84、Android を 85 とした。両ビルドの間のソース変更はビルド番号の更新のみ。
- 開発版であり、リリースへの公開や実機へのインストールは行っていない。

## Windows ビルド84

- `flutter build windows --release --no-pub` は成功。`tmhb.exe` の ProductVersion / FileVersion は `1.6.0+84`。
- 既存のビルド出力には廃止済みの動画・保管庫プラグイン DLL が残っていた。生成されたプラグイン構成および空のネイティブアセット一覧を確認した上で、実行ファイル、Flutter ランタイム DLL、再生成された `data`、`LICENSE` を別 ZIP に収め、旧 DLL を含めなかった。既存の出力ファイルは削除していない。
- `~/Downloads/TorneMobileHomeBrew-1.6.0-build84-windows.zip`、21,252,978 bytes、SHA-256 `9fe0644b597eddd3dd5d03d53eaab99e7527af2e939404849ca7dc16b4550771`。
- ZIP の CRC と全23ファイルの内容を元ファイルと SHA-256 で照合し、動画・保管庫の旧プラグイン名を含まないことを確認した。アプリの起動および nasne との操作は未確認。

## Android ビルド85

- `flutter build apk --release --flavor standard --no-pub` は成功。`aapt dump badging` で `com.markun.tmhb`、versionName `1.6.0`、versionCode `85` を確認。
- 配布用署名の設定がなかったため、`apksigner verify --print-certs` で Android Debug 署名と確認した。配布用署名版から上書き更新できない。データ保護のため、既存アプリのアンインストールは案内しない。
- `~/Downloads/TorneMobileHomeBrew-1.6.0-build85-debug-signed.apk`、60,610,592 bytes、SHA-256 `1db82917fafea36db0ef82d72fc809f4e7cbaee348badb48a88a189b9955844ae`。ビルド出力とコピー先のハッシュが一致した。
- APK 内に `libmpv`、`mediakit`、`media_kit`、`libtmhb_fcntl` を含むエントリがないことを確認した。

## 検証・未確認

- `flutter analyze --no-pub`: 問題なし。
- `flutter test --no-pub --reporter expanded test\app_version_test.dart test\settings_no_playback_test.dart test\start_tab_test.dart test\providers_test.dart`: 13件成功。
- Android 端末はビルド時に接続されておらず、Android・Windows の今回の成果物の起動、録画一覧・予約・番組表などの実機動作は未確認。配布用署名 APK、iOS・macOS・Linux のビルドは今回作成していない。
