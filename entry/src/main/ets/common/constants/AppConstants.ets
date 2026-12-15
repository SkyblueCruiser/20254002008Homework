/**
 * 全局常量：数据库、偏好设置键、可选图标与颜色
 */
export class AppConstants {
  /** 关系型数据库文件名 */
  static readonly DB_NAME: string = 'habittrack.db';
  /** Preferences 首选项文件名 */
  static readonly PREFS_NAME: string = 'habittrack_prefs';

  /** 习惯表 */
  static readonly TABLE_HABIT: string = 'habit';
  /** 打卡记录表 */
  static readonly TABLE_CHECKIN: string = 'check_in';

  /** 首选项键：通知提醒 / 振动反馈 / 上次定位 */
  static readonly KEY_NOTIFY: string = 'notifyEnabled';
  static readonly KEY_VIBRATE: string = 'vibrateEnabled';
  static readonly KEY_PLACE: string = 'lastPlace';
  static readonly KEY_PLACE_TIME: string = 'lastPlaceTime';

  /** 可选图标 */
  static readonly ICONS: string[] = [
    '⭐', '🏃', '📚', '💧', '🧘', '🎨',
    '🎵', '🌙', '🥗', '🚴', '📝', '🧹'
  ];

  /** 可选主题色 */
  static readonly COLORS: number[] = [
    0xFF4C8DFF, 0xFF34A853, 0xFFFF8A3D, 0xFFE8505B,
    0xFF9B6BFF, 0xFF00B8A9, 0xFFFFB300, 0xFF5C6BC0
  ];

  /** 主题色：主色 / 背景 / 卡片 / 主文字 / 次文字 */
  static readonly COLOR_PRIMARY: number = 0xFF4C8DFF;
  static readonly COLOR_BG: number = 0xFFF2F5F8;
  static readonly COLOR_CARD: number = 0xFFFFFFFF;
  static readonly COLOR_TEXT: number = 0xFF1F2D3D;
  static readonly COLOR_SUB: number = 0xFF8A9AAA;
  static readonly COLOR_SUCCESS: number = 0xFF34A853;
  static readonly COLOR_DANGER: number = 0xFFE8505B;

  /** 应用版本 */
  static readonly VERSION: string = '1.0.0';
}
