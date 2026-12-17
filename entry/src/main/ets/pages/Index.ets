import { common } from '@kit.AbilityKit';
import { HabitStat, calcStreak, percent } from '../model/StatsModel';
import { Habit } from '../model/Habit';
import { HabitDao } from '../data/HabitDao';
import { AppPrefs } from '../data/AppPrefs';
import { AppConstants } from '../common/constants/AppConstants';
import { todayKey, prettyDate } from '../common/utils/DateUtil';
import { DeviceCapability } from '../common/utils/DeviceCapability';

/** 跳转详情页时传递的参数 */
interface DetailParam {
  id: number;
}

/**
 * 首页：今日打卡
 *  - 顶部：日期 + 进入"统计 / 我的"
 *  - 今日进度卡片
 *  - 习惯列表：点右侧按钮打卡/取消（振动反馈），点整行进入详情
 *  - 右下角 + ：新建习惯
 * 数据全部来自 HabitDao（Rdb），每次 onPageShow 重新加载
 */
@Entry
@Component
struct Index {
  @State stats: HabitStat[] = [];
  @State doneCount: number = 0;
  @State totalCount: number = 0;
  @State today: string = todayKey();
  @State vibrateOn: boolean = true;

  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  onPageShow(): void {
    this.reload();
  }

  /** 从数据库重新加载今日状态 */
  async reload(): Promise<void> {
    const ctx: common.UIAbilityContext = this.ctx();
    this.today = todayKey();
    this.vibrateOn = await AppPrefs.getBool(ctx, AppConstants.KEY_VIBRATE, true);
    const habits: Habit[] = await HabitDao.listHabits(ctx);
    const list: HabitStat[] = [];
    let done: number = 0;
    for (let i = 0; i < habits.length; i++) {
      const dates: string[] = await HabitDao.datesOfHabit(ctx, habits[i].id);
      const stat: HabitStat = new HabitStat();
      stat.habit = habits[i];
      stat.total = dates.length;
      stat.streak = calcStreak(dates, this.today);
      stat.doneToday = dates.indexOf(this.today) >= 0;
      if (stat.doneToday) {
        done++;
      }
      list.push(stat);
    }
    this.stats = list;
    this.doneCount = done;
    this.totalCount = habits.length;
  }

  /** 打卡 / 取消打卡 */
  async toggleCheck(stat: HabitStat): Promise<void> {
    const ctx: common.UIAbilityContext = this.ctx();
    const wasDone: boolean = stat.doneToday;
    if (wasDone) {
      await HabitDao.cancelCheckIn(ctx, stat.habit.id, this.today);
    } else {
      await HabitDao.checkIn(ctx, stat.habit.id, this.today);
      if (this.vibrateOn) {
        DeviceCapability.vibrate();
      }
    }
    await this.reload();
    this.getUIContext().getPromptAction().showToast({
      message: wasDone ? '已取消今日打卡' : `已完成「${stat.habit.name}」打卡`
    });
  }

  private push(url: string, params?: Object): void {
    this.getUIContext().getRouter().pushUrl({ url: url, params: params }).catch((err: Error) => {
      console.error('HabitTrack pushUrl failed: ' + JSON.stringify(err));
    });
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        // ---------- 顶部标题栏 ----------
        Row() {
          Column() {
            Text('今日打卡')
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppConstants.COLOR_TEXT)
            Text(prettyDate(this.today))
              .fontSize(13)
              .fontColor(AppConstants.COLOR_SUB)
              .margin({ top: 4 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text('统计')
            .fontSize(15)
            .fontColor(AppConstants.COLOR_PRIMARY)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(14)
            .backgroundColor(0xFFE8F0FF)
            .onClick(() => {
              this.push('pages/Stats');
            })

          Text('我的')
            .fontSize(15)
            .fontColor(AppConstants.COLOR_PRIMARY)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(14)
            .backgroundColor(0xFFE8F0FF)
            .margin({ left: 8 })
            .onClick(() => {
              this.push('pages/About');
            })
        }
        .width('100%')
        .padding({ left: 18, right: 18, top: 14, bottom: 8 })

        // ---------- 今日进度卡片 ----------
        Column() {
          Row() {
            Text('今日进度').fontSize(15).fontColor(AppConstants.COLOR_SUB)
            Blank()
            Text(`${this.doneCount} / ${this.totalCount}`)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppConstants.COLOR_PRIMARY)
          }
          .width('100%')

          Progress({
            value: this.doneCount,
            total: this.totalCount <= 0 ? 1 : this.totalCount,
            type: ProgressType.Linear
          })
            .width('100%')
            .color(AppConstants.COLOR_PRIMARY)
            .margin({ top: 10 })

          Text(this.totalCount === 0
            ? '还没有习惯，点右下角 + 添加第一个吧'
            : (this.doneCount === this.totalCount
              ? '太棒了，今天的习惯全部完成！'
              : `已完成 ${percent(this.doneCount, this.totalCount)}%，继续加油`))
            .fontSize(12)
            .fontColor(AppConstants.COLOR_SUB)
            .width('100%')
            .margin({ top: 10 })
        }
        .width('92%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius(16)
        .margin({ bottom: 12 })

        // ---------- 习惯列表 ----------
        if (this.stats.length === 0) {
          Column() {
            Text('🌱').fontSize(48)
            Text('今天还没有习惯')
              .fontSize(17)
              .fontColor(AppConstants.COLOR_TEXT)
              .margin({ top: 12 })
            Text('点右下角的 + ，添加一个你想坚持的习惯')
              .fontSize(13)
              .fontColor(AppConstants.COLOR_SUB)
              .margin({ top: 6 })
          }
          .width('100%')
          .padding({ top: 60 })
          .layoutWeight(1)
        } else {
          List({ space: 10 }) {
            ForEach(this.stats, (stat: HabitStat) => {
              ListItem() {
                Row() {
                  Text(stat.habit.icon)
                    .fontSize(24)
                    .width(46)
                    .height(46)
                    .textAlign(TextAlign.Center)
                    .borderRadius(14)
                    .backgroundColor(stat.habit.color)

                  Column() {
                    Text(stat.habit.name)
                      .fontSize(17)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(AppConstants.COLOR_TEXT)
                    Text(stat.streak > 0
                      ? `连续 ${stat.streak} 天 · 累计 ${stat.total} 次`
                      : `累计 ${stat.total} 次`)
                      .fontSize(12)
                      .fontColor(AppConstants.COLOR_SUB)
                      .margin({ top: 4 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .margin({ left: 12 })
                  .layoutWeight(1)

                  Button(stat.doneToday ? '✓ 已打卡' : '打卡')
                    .type(ButtonType.Capsule)
                    .height(34)
                    .fontSize(14)
                    .fontColor(stat.doneToday ? Color.White : AppConstants.COLOR_PRIMARY)
                    .backgroundColor(stat.doneToday ? AppConstants.COLOR_SUCCESS : 0xFFE8F0FF)
                    .onClick(() => {
                      this.toggleCheck(stat);
                    })
                }
                .width('100%')
                .padding(14)
                .backgroundColor(Color.White)
                .borderRadius(16)
                .onClick(() => {
                  const param: DetailParam = { id: stat.habit.id };
                  this.push('pages/Detail', param);
                })
              }
            }, (stat: HabitStat) =>
              `${stat.habit.id}-${stat.total}-${stat.streak}-${stat.doneToday}`)
          }
          .width('100%')
          .layoutWeight(1)
          .padding({ left: 16, right: 16, bottom: 90 })
          .scrollBar(BarState.Off)
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppConstants.COLOR_BG)

      // ---------- 悬浮"新建"按钮 ----------
      Button('+')
        .width(56)
        .height(56)
        .borderRadius(28)
        .fontSize(30)
        .fontColor(Color.White)
        .backgroundColor(AppConstants.COLOR_PRIMARY)
        .margin({ right: 20, bottom: 24 })
        .onClick(() => {
          this.push('pages/AddHabit');
        })
    }
    .width('100%')
    .height('100%')
  }
}
