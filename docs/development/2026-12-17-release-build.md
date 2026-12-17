# 1.7.0 リリース用ビルド

## 対象と判断

- 基点: `e8fcce0`、作業ブランチ `feature/remove-playback`。利用者から Android・Windows の実機で今回の機能が成立したとの確認と、バージョンを `1.7.0` とする指定を受けた。
- 利用者から、確認に使用したビルド番号、端末の種類、具体的な操作範囲の報告は受けていない。他の OS については今回確認していない。
- バージョンを `1.6.0` から `1.7.0` に更新してビルド番号をリセット。Windows をビルド1、Android をビルド2・3とした。
- GitHub Releases への公開は行っていない。公開後のバージョンと区別するため、README の既存リリースの説明はそのままにし、Android・Windows の実機確認状況を更新した。

## Windows ビルド1

- `flutter build windows --release --no-pub` は成功。`tmhb.exe` の ProductVersion / FileVersion は `1.7.0+1`。
- 過去のビルド出力に残る動画・保管庫プラグイン DLL を除き、Windows ランタイム、再生成された `data`、`LICENSE` を ZIP にまとめた。既存の出力は削除していない。
- `~/Downloads/TorneMobileHomeBrew-1.7.0-build1-windows.zip`、21,252,942 bytes、SHA-256 `5ce1d6b6a9882c4bb4c6101f82b8873b474a0f6ac94ef6b511299127636223b4`。
- ZIP の CRC と全23ファイルの内容を元ファイルと SHA-256 で照合し、廃止した動画・保管庫プラグインを含まないことを確認した。今回生成した ZIP の起動確認は行っていない。

## Android ビルド2と更新番号

- 当初のビルド2は指定された個人用キーストアで署名に成功したが、Android の `versionCode` が `2` だった。`aapt dump badging` で以前の個人署名版ビルド76は `76` と確認したため、ビルド2は同じ署名でも通常の上書き更新ができない。ビルド2は配布対象にしない。
- 原因は、Android がビルド番号をそのまま `versionCode` としていたこと。アプリのビルド番号はバージョン更新時に1に戻す規約だが、Android はアプリ更新時に増加する `versionCode` を要求する。
- `android/app/build.gradle.kts` で、Android の `versionCode` を `major * 100000000 + minor * 1000000 + patch * 10000 + build` とした。アプリに表示するビルド番号は変更せず、番号が範囲外の場合はビルドを失敗させる。対応範囲は major 0〜20、minor・patch 0〜99、build 1〜9999。Android のバージョン番号の上限を超えない。
- 既存の分割 APK を対象にした検証は実施していない。今回配布対象の Android 成果物は標準版の単一 APK。

## Android ビルド3

- 利用者指定の個人用キーストアを使用。パスワードは利用者が VS Code ターミナルで入力し、チャットには送られていない。
- `tool/build_android_personal.ps1` の固定されていたバージョン・ファイル名の検証を、`pubspec.yaml` のバージョンとビルド番号に連動するよう更新した。署名とキーストア証明書の一致検証、および既存ファイルを上書きしない動作は維持した。
- `flutter build apk --release --flavor standard --no-pub` は成功。スクリプトが署名の検証とキーストア証明書との一致を確認してから Downloads にコピーした。
- `aapt dump badging` で `com.markun.tmhb`、versionName `1.7.0`、versionCode `107000003` を確認。`apksigner` で以前の個人用ビルド76との署名証明書の一致も確認した。ただし、現在端末にインストール済みのアプリの署名と更新番号は確認できていない。署名が異なるアプリは上書き更新できないため、既存アプリの削除を前提にしない。直前のデバッグ署名版ビルド85からも署名が異なるため更新できない。
- `~/Downloads/TorneMobileHomeBrew-1.7.0-build3.apk`、60,610,596 bytes、SHA-256 `c8b672d2a9b016ac2e465e7693d9dd965740012b63f0b74e7890a7274d5b442f`。APK とビルド出力の SHA-256 が一致し、APK 内に `libmpv`、`mediakit`、`media_kit`、`libtmhb_fcntl` を含むエントリがないことを確認した。

## 検証・未確認

- `flutter analyze --no-pub`: 問題なし。
- `flutter test --no-pub --reporter expanded test\app_version_test.dart test\settings_no_playback_test.dart test\start_tab_test.dart test\providers_test.dart`: 13件成功。
- PowerShell の構文解析、Gradle の `:app:tasks --offline --quiet` による Android 設定の読み込み、実際の APK のバージョン番号を検証した。署名スクリプトは今回のビルド・署名・コピーで実行成功。
- Gradle の設定に一時的な検証用初期化スクリプトで版数を渡し、`1.6.99+9999` → `106999999`、`1.7.0+1` → `107000001`、`20.99.99+9999` → `2099999999` を確認。範囲外の `21.0.0+1` は設定時にエラーとなることを確認した。
- 今回の配布対象ビルド1・3の実機起動と、端末にある既存アプリとの署名・更新番号の適合は未確認。IPA と iOS・macOS・Linux 版は今回ビルドしていない。
