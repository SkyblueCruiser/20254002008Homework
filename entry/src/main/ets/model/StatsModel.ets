import { Habit } from './Habit';
import { shiftDay } from '../common/utils/DateUtil';

/**
 * 统计相关的视图模型与纯函数（不碰数据库，方便复用）
 */

/** 首页列表里每个习惯的今日状态 */
export class HabitStat {
  habit: Habit = new Habit();
  /** 累计打卡次数 */
  total: number = 0;
  /** 当前连续打卡天数 */
  streak: number = 0;
  /** 今天是否已打卡 */
  doneToday: boolean = false;
}

/** 近 7 天趋势里的一天 */
export class DayCount {
  date: string = '';
  label: string = '';
  count: number = 0;
  isToday: boolean = false;
}

/** 统计页顶部概览 */
export class Overview {
  habitCount: number = 0;
  totalCheckIns: number = 0;
  bestStreak: number = 0;
  doneToday: number = 0;
  todayPercent: number = 0;
}

/**
 * 计算连续打卡天数：
 * 今天已打卡就从今天往回数；今天还没打就从昨天往回数（避免"今天没打就断签"）。
 */
export function calcStreak(dates: string[], today: string): number {
  const set: Set<string> = new Set<string>();
  for (let i = 0; i < dates.length; i++) {
    set.add(dates[i]);
  }
  let cur: string = set.has(today) ? today : shiftDay(today, -1);
  let streak: number = 0;
  while (set.has(cur)) {
    streak++;
    cur = shiftDay(cur, -1);
  }
  return streak;
}

/** 百分比（整数，0~100） */
export function percent(part: number, total: number): number {
  if (total <= 0) {
    return 0;
  }
  return Math.round(part * 100 / total);
}
