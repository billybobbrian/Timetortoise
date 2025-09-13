// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'タイム・トータス';

  @override
  String get home => 'ホーム';

  @override
  String get goals => '目標';

  @override
  String get schedule => 'スケジュール';

  @override
  String get stats => '統計';

  @override
  String get settings => '設定';

  @override
  String get dailyScreenTime => '日次スクリーンタイム';

  @override
  String get createCustomGoal => 'カスタム目標を作成';

  @override
  String get goalName => '目標名';

  @override
  String get setTimeLimit => '時間制限を設定';

  @override
  String get selectApps => 'アプリを選択';

  @override
  String get suggestions => '提案: ソーシャルメディア、ゲーム、エンターテイメント、ショッピング、ニュース・読書、デート';

  @override
  String get cancel => 'キャンセル';

  @override
  String get addGoal => '目標を追加';

  @override
  String selected(int count) {
    return '$count選択済み';
  }

  @override
  String get notifications => '通知 - セッションアラート用（オプション）';

  @override
  String get enableNotifications => '通知を有効にする';

  @override
  String get notificationsSubtitle => 'リマインダーとモチベーションメッセージを受け取る';

  @override
  String get appearance => '外観';

  @override
  String get language => '言語';

  @override
  String get goalNotifications => '目標通知';

  @override
  String get approachingLimitNotification => '制限接近通知';

  @override
  String get approachingLimitSubtitle => '目標に近づいた時に通知する';

  @override
  String get threshold => 'しきい値';

  @override
  String get workMode => 'ワークモード';

  @override
  String get enableWorkMode => 'ワークモードを有効にする';

  @override
  String get workModeSubtitle => '作業時間を自動的に追跡';

  @override
  String get workHours => '作業時間';

  @override
  String get account => 'アカウント';

  @override
  String get profile => 'プロフィール';

  @override
  String get privacy => 'プライバシー';

  @override
  String get helpSupport => 'ヘルプとサポート';

  @override
  String get about => 'について';

  @override
  String get logout => 'ログアウト';

  @override
  String streak(int days) {
    return '連続: $days日';
  }

  @override
  String get dailyScreenTimeAverage => '日次スクリーンタイム平均';

  @override
  String get frequentlyUsedApps => 'よく使うアプリ';

  @override
  String get weeklyOverview => '週間概要';

  @override
  String get milestones => 'マイルストーン';

  @override
  String get noMilestonesYet => 'まだマイルストーンがありません。頑張ってください！';

  @override
  String get loading => '読み込み中...';

  @override
  String get error => 'エラー';

  @override
  String get noDataAvailable => 'データがありません';

  @override
  String upFromLastWeek(String percent) {
    return '先週比$percent%増加';
  }

  @override
  String downFromLastWeek(String percent) {
    return '先週比$percent%減少';
  }

  @override
  String get instantFocus => 'インスタントフォーカス';

  @override
  String get instantFocusSubtitle => 'クイックタイマーを設定し、気を散らすアプリをブロックします。';

  @override
  String get activeSchedule => 'アクティブスケジュール';

  @override
  String get noSchedulesYet => 'まだスケジュールがありません。';

  @override
  String get timeRemaining => '残り時間';

  @override
  String get errorLoadingUsage => '使用状況の読み込みエラー: ';

  @override
  String get noUsageDataAvailable => '使用データがありません。';

  @override
  String get enableScreenTimeTracking => 'スクリーンタイム追跡を有効にする';

  @override
  String get todaysUsage => '今日の使用状況';

  @override
  String get socialMedia => 'ソーシャルメディア';

  @override
  String get entertainment => 'エンターテイメント';

  @override
  String get productivity => '生産性';

  @override
  String get gaming => 'ゲーム';

  @override
  String get other => 'その他';

  @override
  String get social => 'ソーシャル';

  @override
  String get games => 'ゲーム';

  @override
  String get browsing => 'ブラウジング';

  @override
  String get communication => 'コミュニケーション';

  @override
  String get noActiveSchedule => 'アクティブなスケジュールがありません';

  @override
  String get manage => '管理';

  @override
  String get viewSchedule => 'スケジュールを表示';

  @override
  String get stopBlocking => 'ブロックを停止';

  @override
  String get focusModeActive => 'フォーカスモード有効';

  @override
  String get yourPrivacyIsProtected => 'あなたのプライバシーは保護されています';

  @override
  String get privacyDescription =>
      'すべてのデータはあなたのデバイスに保存されます。インターネット、クラウドサービス、または第三者と共有されることはありません。';

  @override
  String get whatWeStoreLocally => 'ローカルに保存するもの:';

  @override
  String get appUsageForScreenTime => 'スクリーンタイム計算のためのアプリ使用状況';

  @override
  String get yourSchedulesAndGoals => 'あなたのスケジュールと目標';

  @override
  String get appPreferencesAndSettings => 'アプリの設定とプリファレンス';

  @override
  String get permissionsWeUse => '使用する権限:';

  @override
  String get accessibilityService => 'アクセシビリティサービス - フォーカス中のアプリをブロックするため';

  @override
  String get usageStats => '使用統計 - スクリーンタイムを追跡するため';

  @override
  String get youHaveCompleteControl =>
      'あなたは完全なコントロールを持っています - いつでもすべてのデータを削除するか、アンインストールしてすべてを永続的に削除できます。';
}
