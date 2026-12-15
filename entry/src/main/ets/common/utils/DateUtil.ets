/**
 * 日期工具：业务上统一用 'YYYY-MM-DD' 字符串表示一天
 */

/** Date -> 'YYYY-MM-DD' */
export function dateKey(d: Date): string {
  const y: number = d.getFullYear();
  const m: number = d.getMonth() + 1;
  const day: number = d.getDate();
  return `${y}-${m < 10 ? '0' + m : m}-${day < 10 ? '0' + day : day}`;
}

/** 今天 */
export function todayKey(): string {
  return dateKey(new Date());
}

/** 'YYYY-MM-DD' 加减天数，返回新的 key */
export function shiftDay(key: string, delta: number): string {
  const parts: string[] = key.split('-');
  const d: Date = new Date(Number.parseInt(parts[0], 10), Number.parseInt(parts[1], 10) - 1,
    Number.parseInt(parts[2], 10));
  d.setDate(d.getDate() + delta);
  return dateKey(d);
}

/** 最近 n 天（含今天），按时间从早到晚 */
export function lastNDays(n: number, today: string): string[] {
  const list: string[] = [];
  for (let i = n - 1; i >= 0; i--) {
    list.push(shiftDay(today, -i));
  }
  return list;
}

/** 星期几的短写法：一 二 三 四 五 六 日 */
export function weekdayShort(key: string): string {
  const parts: string[] = key.split('-');
  const d: Date = new Date(Number.parseInt(parts[0], 10), Number.parseInt(parts[1], 10) - 1,
    Number.parseInt(parts[2], 10));
  const names: string[] = ['日', '一', '二', '三', '四', '五', '六'];
  return names[d.getDay()];
}

/** 2026-12-18 -> 12月18日 星期五 */
export function prettyDate(key: string): string {
  const parts: string[] = key.split('-');
  return `${Number.parseInt(parts[1], 10)}月${Number.parseInt(parts[2], 10)}日 星期${weekdayShort(key)}`;
}

/** 时间戳 -> 'HH:mm' */
export function timeText(ts: number): string {
  const d: Date = new Date(ts);
  const h: number = d.getHours();
  const m: number = d.getMinutes();
  return `${h < 10 ? '0' + h : h}:${m < 10 ? '0' + m : m}`;
}
