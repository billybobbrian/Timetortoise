// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '时间乌龟';

  @override
  String get home => '首页';

  @override
  String get goals => '目标';

  @override
  String get schedule => '日程';

  @override
  String get stats => '统计';

  @override
  String get settings => '设置';

  @override
  String get dailyScreenTime => '每日屏幕时间';

  @override
  String get createCustomGoal => '创建自定义目标';

  @override
  String get goalName => '目标名称';

  @override
  String get setTimeLimit => '设置时间限制';

  @override
  String get selectApps => '选择应用';

  @override
  String get suggestions => '建议: 社交媒体、游戏、娱乐、购物、新闻阅读、约会';

  @override
  String get cancel => '取消';

  @override
  String get addGoal => '添加目标';

  @override
  String selected(int count) {
    return '已选择$count个';
  }

  @override
  String get notifications => '通知 - 用于会话提醒（可选）';

  @override
  String get enableNotifications => '启用通知';

  @override
  String get notificationsSubtitle => '接收提醒和激励消息';

  @override
  String get appearance => '外观';

  @override
  String get language => '语言';

  @override
  String get goalNotifications => '目标通知';

  @override
  String get approachingLimitNotification => '接近限制通知';

  @override
  String get approachingLimitSubtitle => '当您即将达到目标时通知';

  @override
  String get threshold => '阈值';

  @override
  String get workMode => '工作模式';

  @override
  String get enableWorkMode => '启用工作模式';

  @override
  String get workModeSubtitle => '自动跟踪工作时间';

  @override
  String get workHours => '工作时间';

  @override
  String get account => '账户';

  @override
  String get profile => '个人资料';

  @override
  String get privacy => '隐私';

  @override
  String get helpSupport => '帮助与支持';

  @override
  String get about => '关于';

  @override
  String get logout => '退出登录';

  @override
  String streak(int days) {
    return '连续: $days天';
  }

  @override
  String get dailyScreenTimeAverage => '每日屏幕时间平均值';

  @override
  String get frequentlyUsedApps => '常用应用';

  @override
  String get weeklyOverview => '每周概览';

  @override
  String get milestones => '里程碑';

  @override
  String get noMilestonesYet => '还没有里程碑。继续加油！';

  @override
  String get loading => '加载中...';

  @override
  String get error => '错误';

  @override
  String get noDataAvailable => '暂无数据';

  @override
  String upFromLastWeek(String percent) {
    return '比上周增加$percent%';
  }

  @override
  String downFromLastWeek(String percent) {
    return '比上周减少$percent%';
  }

  @override
  String get instantFocus => '即时专注';

  @override
  String get instantFocusSubtitle => '设置快速计时器并阻止分散注意力的应用。';

  @override
  String get activeSchedule => '活跃日程';

  @override
  String get noSchedulesYet => '还没有日程。';

  @override
  String get timeRemaining => '剩余时间';

  @override
  String get errorLoadingUsage => '加载使用情况时出错: ';

  @override
  String get noUsageDataAvailable => '没有可用的使用数据。';

  @override
  String get enableScreenTimeTracking => '启用屏幕时间跟踪';

  @override
  String get todaysUsage => '今日使用情况';

  @override
  String get socialMedia => '社交媒体';

  @override
  String get entertainment => '娱乐';

  @override
  String get productivity => '生产力';

  @override
  String get gaming => '游戏';

  @override
  String get other => '其他';

  @override
  String get social => '社交';

  @override
  String get games => '游戏';

  @override
  String get browsing => '浏览';

  @override
  String get communication => '通讯';

  @override
  String get noActiveSchedule => '没有活跃日程';

  @override
  String get manage => '管理';

  @override
  String get viewSchedule => '查看日程';

  @override
  String get stopBlocking => '停止阻止';

  @override
  String get focusModeActive => '专注模式已激活';

  @override
  String get yourPrivacyIsProtected => '您的隐私受到保护';

  @override
  String get privacyDescription => '您的所有数据都保存在您的设备上。不会上传到互联网、云服务或与第三方共享。';

  @override
  String get whatWeStoreLocally => '我们本地存储的内容：';

  @override
  String get appUsageForScreenTime => '用于屏幕时间计算的应用程序使用情况';

  @override
  String get yourSchedulesAndGoals => '您的日程和目标';

  @override
  String get appPreferencesAndSettings => '应用程序偏好设置';

  @override
  String get permissionsWeUse => '我们使用的权限：';

  @override
  String get accessibilityService => '无障碍服务 - 在专注期间阻止应用程序';

  @override
  String get usageStats => '使用统计 - 跟踪您的屏幕时间';

  @override
  String get youHaveCompleteControl => '您拥有完全控制权 - 随时删除所有数据或卸载以永久删除所有内容。';
}
