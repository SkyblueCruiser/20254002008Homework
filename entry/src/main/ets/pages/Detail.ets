import { common } from '@kit.AbilityKit';
import { AppConstants } from '../common/constants/AppConstants';
import { Habit } from '../model/Habit';
import { CheckInRecord } from '../model/CheckInRecord';
import { HabitDao } from '../data/HabitDao';
import { calcStreak } from '../model/StatsModel';
import { todayKey, lastNDays, prettyDate, dateKey, timeText, weekdayShort } from '../common/utils/DateUtil';
import { StatCell } from '../view/StatCell';

interface DetailParams {
  id: number;
}

/**
 * 习惯详情页：接收首页传来的 id（router params）
 *  - 展示习惯信息、连续天数、累计次数、最近 7 天打卡情况
 *  - 展示最近 10 条打卡记录
 *  - 支持删除（弹确认框，连同打卡记录一起删），删除后返回首页
 */
@Entry
@Component
struct Detail {
  @State habitId: number = 0;
  @State name: string = '';
  @State icon: string = '⭐';
  @State color: number = 0xFF4C8DFF;
  @State cover: string = '';
  @State createdAt: number = 0;
  @State dates: string[] = [];
  @State records: CheckInRecord[] = [];
  @State streak: number = 0;
  @State total: number = 0;
  @State week: string[] = [];
  @State today: string = todayKey();
  @State notFound: boolean = false;
  @State doneToday: boolean = false;

  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  aboutToAppear(): void {
    const params: DetailParams = this.getUIContext().getRouter().getParams() as DetailParams;
    if (params !== undefined && params !== null && params.id !== undefined) {
      this.habitId = params.id;
    }
  }

  onPageShow(): void {
    this.reload();
  }

  async reload(): Promise<void> {
    if (this.habitId <= 0) {
      this.notFound = true;
      return;
    }
    const ctx: common.UIAbilityContext = this.ctx();
    const habit: Habit | null = await HabitDao.getHabit(ctx, this.habitId);
    if (habit === null) {
      this.notFound = true;
      return;
    }
    this.name = habit.name;
    this.icon = habit.icon;
    this.color = habit.color;
    this.cover = habit.cover;
    this.createdAt = habit.createdAt;
    this.today = todayKey();
    const dates: string[] = await HabitDao.datesOfHabit(ctx, this.habitId);
    this.dates = dates;
    this.total = dates.length;
    this.streak = calcStreak(dates, this.today);
    this.doneToday = dates.indexOf(this.today) >= 0;
    this.records = await HabitDao.recordsOfHabit(ctx, this.habitId, 10);
    this.week = lastNDays(7, this.today);
  }

  /** 删除：先弹确认框（promptAction.showDialog），确认后删库并返回 */
  async deleteHabit(): Promise<void> {
    const res = await this.getUIContext().getPromptAction().showDialog({
      title: '删除习惯',
      message: `确定删除「${this.name}」吗？它的打卡记录也会一并删除。`,
      buttons: [
        { text: '取消', color: '#8A9AAA' },
        { text: '删除', color: '#E8505B' }
      ]
    });
    if (res.index === 1) {
      await HabitDao.deleteHabit(this.ctx(), this.habitId);
      this.getUIContext().getPromptAction().showToast({ message: '已删除' });
      this.getUIContext().getRouter().back();
    }
  }

  build() {
    Column() {
      // 顶部返回栏
      Row() {
        Text('‹ 返回')
          .fontSize(16)
          .fontColor(AppConstants.COLOR_PRIMARY)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })
        Blank()
        Text('习惯详情').fontSize(18).fontWeight(FontWeight.Bold).fontColor(AppConstants.COLOR_TEXT)
        Blank()
        Text('　　').fontSize(16)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      if (this.notFound) {
        Column() {
          Text('🤔').fontSize(44)
          Text('没有找到这个习惯').fontSize(16).fontColor(AppConstants.COLOR_TEXT).margin({ top: 12 })
          Button('返回首页')
            .type(ButtonType.Capsule)
            .height(40)
            .fontSize(15)
            .margin({ top: 18 })
            .backgroundColor(AppConstants.COLOR_PRIMARY)
            .onClick(() => {
              this.getUIContext().getRouter().back();
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            // 习惯抬头
            Row() {
              Text(this.icon)
                .fontSize(34)
                .width(64)
                .height(64)
                .textAlign(TextAlign.Center)
                .borderRadius(20)
                .backgroundColor(this.color)

              Column() {
                Text(this.name)
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(AppConstants.COLOR_TEXT)
                Text(`创建于 ${this.createdAt > 0 ? dateKey(new Date(this.createdAt)) : '—'}`)
                  .fontSize(12)
                  .fontColor(AppConstants.COLOR_SUB)
                  .margin({ top: 6 })
              }
              .alignItems(HorizontalAlign.Start)
              .margin({ left: 14 })
              .layoutWeight(1)
            }
            .width('100%')
            .margin({ top: 8, bottom: 16 })

            // 封面（新建时从相册选的图片，URI 存在数据库里）
            if (this.cover.length > 0) {
              Image(this.cover)
                .width('100%')
                .height(150)
                .borderRadius(16)
                .objectFit(ImageFit.Cover)
                .margin({ bottom: 12 })
            }

            // 三个指标
            Row({ space: 10 }) {
              StatCell({ title: '连续天数', value: `${this.streak}`, color: AppConstants.COLOR_PRIMARY })
              StatCell({ title: '累计次数', value: `${this.total}`, color: AppConstants.COLOR_SUCCESS })
              StatCell({
                title: '今日状态',
                value: this.doneToday ? '已打卡' : '未打卡',
                color: this.doneToday ? AppConstants.COLOR_SUCCESS : AppConstants.COLOR_SUB
              })
            }
            .width('100%')

            // 最近 7 天
            Column() {
              Text('最近 7 天').fontSize(15).fontWeight(FontWeight.Medium).fontColor(AppConstants.COLOR_TEXT)
                .width('100%').margin({ bottom: 12 })
              Row() {
                ForEach(this.week, (d: string) => {
                  Column() {
                    Column()
                      .width(26)
                      .height(26)
                      .borderRadius(13)
                      .backgroundColor(this.dates.indexOf(d) >= 0 ? this.color : 0xFFE3EAF2)
                    Text(weekdayShort(d))
                      .fontSize(11)
                      .fontColor(d === this.today ? AppConstants.COLOR_PRIMARY : AppConstants.COLOR_SUB)
                      .margin({ top: 6 })
                  }
                  .layoutWeight(1)
                }, (d: string) => d)
              }
              .width('100%')
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Color.White)
            .borderRadius(16)
            .margin({ top: 12, bottom: 12 })

            // 最近打卡记录
            Column() {
              Text('最近打卡记录').fontSize(15).fontWeight(FontWeight.Medium).fontColor(AppConstants.COLOR_TEXT)
                .width('100%').margin({ bottom: 10 })

              if (this.records.length === 0) {
                Text('还没有打卡记录，回首页打个卡吧')
                  .fontSize(13)
                  .fontColor(AppConstants.COLOR_SUB)
                  .width('100%')
              } else {
                ForEach(this.records, (r: CheckInRecord) => {
                  Row() {
                    Text('●').fontSize(10).fontColor(this.color)
                    Text(prettyDate(r.date))
                      .fontSize(14)
                      .fontColor(AppConstants.COLOR_TEXT)
                      .margin({ left: 8 })
                    Blank()
                    Text(timeText(r.timestamp)).fontSize(13).fontColor(AppConstants.COLOR_SUB)
                  }
                  .width('100%')
                  .padding({ top: 8, bottom: 8 })
                }, (r: CheckInRecord) => r.id.toString())
              }
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Color.White)
            .borderRadius(16)
            .alignItems(HorizontalAlign.Start)

            // 删除
            Button('删除这个习惯')
              .type(ButtonType.Capsule)
              .width('100%')
              .height(46)
              .fontSize(16)
              .fontColor(AppConstants.COLOR_DANGER)
              .backgroundColor(0xFFFFEEEE)
              .margin({ top: 22, bottom: 30 })
              .onClick(() => {
                this.deleteHabit();
              })
          }
          .width('100%')
          .padding({ left: 18, right: 18 })
        }
        .layoutWeight(1)
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppConstants.COLOR_BG)
  }
}
