/**
 * 打卡记录模型，对应数据库表 check_in
 * 同一习惯同一天只会有一条记录（UNIQUE(habit_id, date)）
 */
export class CheckInRecord {
  id: number = 0;
  habitId: number = 0;
  /** 打卡日期 YYYY-MM-DD */
  date: string = '';
  /** 打卡时间（毫秒时间戳） */
  timestamp: number = 0;
}
