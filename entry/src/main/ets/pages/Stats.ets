import { common } from '@kit.AbilityKit';
import { AppConstants } from '../common/constants/AppConstants';
import { HabitStat, DayCount, Overview, calcStreak, percent } from '../model/StatsModel';
import { Habit } from '../model/Habit';
import { HabitDao } from '../data/HabitDao';
import { todayKey, lastNDays, weekdayShort } from '../common/utils/DateUtil';
import { StatBar } from '../view/StatBar';
import { DayBar } from '../view/DayBar';
import { StatCell } from '../view/StatCell';

/**
 * 数据统计页（全部由打卡记录实时聚合得出，不额外存统计表）
 *  - 概览：习惯总数 / 累计打卡 / 最长连续 / 今日完成率
 *  - 近 7 天每天的打卡总数（柱状）
 *  - 各习惯累计次数排行
 */
@Entry
@Component
struct Stats {
  @State overview: Overview = new Overview();
  @State days: DayCount[] = [];
  @State bars: HabitStat[] = [];
  @State maxDay: number = 1;
  @State maxTotal: number = 1;

  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  onPageShow(): void {
    this.reload();
  }

  async reload(): Promise<void> {
    const ctx: common.UIAbilityContext = this.ctx();
    const today: string = todayKey();
    const habits: Habit[] = await HabitDao.listHabits(ctx);

    // 1) 每个习惯：累计次数 / 连续天数 / 今日是否打卡
    const stats: HabitStat[] = [];
    let doneToday: number = 0;
    let bestStreak: number = 0;
    for (let i = 0; i < habits.length; i++) {
      const dates: string[] = await HabitDao.datesOfHabit(ctx, habits[i].id);
      const s: HabitStat = new HabitStat();
      s.habit = habits[i];
      s.total = dates.length;
      s.streak = calcStreak(dates, today);
      s.doneToday = dates.indexOf(today) >= 0;
      if (s.doneToday) {
        doneToday++;
      }
      if (s.streak > bestStreak) {
        bestStreak = s.streak;
      }
      stats.push(s);
    }
    stats.sort((a: HabitStat, b: HabitStat) => b.total - a.total);

    // 2) 近 7 天趋势
    const week: string[] = lastNDays(7, today);
    const counts: DayCount[] = await HabitDao.countsSince(ctx, week[0]);
    const map: Map<string, number> = new Map<string, number>();
    for (let i = 0; i < counts.length; i++) {
      map.set(counts[i].date, counts[i].count);
    }
    const days: DayCount[] = [];
    let maxDay: number = 1;
    for (let i = 0; i < week.length; i++) {
      const d: DayCount = new DayCount();
      d.date = week[i];
      d.label = weekdayShort(week[i]);
      const c: number | undefined = map.get(week[i]);
      d.count = c === undefined ? 0 : c;
      d.isToday = week[i] === today;
      if (d.count > maxDay) {
        maxDay = d.count;
      }
      days.push(d);
    }

    // 3) 概览
    const ov: Overview = new Overview();
    ov.habitCount = habits.length;
    ov.totalCheckIns = await HabitDao.totalCheckIns(ctx);
    ov.bestStreak = bestStreak;
    ov.doneToday = doneToday;
    ov.todayPercent = percent(doneToday, habits.length);

    this.overview = ov;
    this.days = days;
    this.bars = stats;
    this.maxDay = maxDay;
    this.maxTotal = stats.length > 0 ? stats[0].total : 1;
  }

  build() {
    Column() {
      Row() {
        Text('‹ 返回')
          .fontSize(16)
          .fontColor(AppConstants.COLOR_PRIMARY)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })
        Blank()
        Text('数据统计').fontSize(18).fontWeight(FontWeight.Bold).fontColor(AppConstants.COLOR_TEXT)
        Blank()
        Text('　　').fontSize(16)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      Scroll() {
        Column() {
          // ---------- 概览 ----------
          Row({ space: 10 }) {
            StatCell({ title: '习惯总数', value: `${this.overview.habitCount}`, color: AppConstants.COLOR_PRIMARY })
            StatCell({ title: '累计打卡', value: `${this.overview.totalCheckIns}`, color: AppConstants.COLOR_SUCCESS })
          }
          .width('100%')

          Row({ space: 10 }) {
            StatCell({ title: '最长连续', value: `${this.overview.bestStreak} 天`, color: 0xFFFF8A3D })
            StatCell({ title: '今日完成率', value: `${this.overview.todayPercent}%`, color: 0xFF9B6BFF })
          }
          .width('100%')
          .margin({ top: 10 })

          // ---------- 近 7 天趋势 ----------
          Column() {
            Text('近 7 天打卡趋势').fontSize(15).fontWeight(FontWeight.Medium)
              .fontColor(AppConstants.COLOR_TEXT).width('100%').margin({ bottom: 14 })
            Row() {
              ForEach(this.days, (d: DayCount) => {
                DayBar({ label: d.label, count: d.count, maxCount: this.maxDay, isToday: d.isToday })
              }, (d: DayCount) => d.date)
            }
            .width('100%')
            .justifyContent(FlexAlign.SpaceAround)
            .alignItems(VerticalAlign.Bottom)
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(16)
          .margin({ top: 12 })

          // ---------- 习惯排行 ----------
          Column() {
            Text('习惯排行（累计次数）').fontSize(15).fontWeight(FontWeight.Medium)
              .fontColor(AppConstants.COLOR_TEXT).width('100%').margin({ bottom: 14 })

            if (this.bars.length === 0) {
              Text('还没有数据，先去添加习惯并打卡吧').fontSize(13).fontColor(AppConstants.COLOR_SUB).width('100%')
            } else {
              ForEach(this.bars, (s: HabitStat) => {
                StatBar({
                  title: s.habit.name,
                  emoji: s.habit.icon,
                  value: s.total,
                  max: this.maxTotal,
                  color: s.habit.color
                })
              }, (s: HabitStat) => `${s.habit.id}-${s.total}`)
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(16)
          .margin({ top: 12, bottom: 30 })
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppConstants.COLOR_BG)
  }
}
