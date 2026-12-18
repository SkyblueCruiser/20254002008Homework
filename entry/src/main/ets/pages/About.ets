import { common } from '@kit.AbilityKit';
import { AppConstants } from '../common/constants/AppConstants';
import { AppPrefs } from '../data/AppPrefs';
import { HabitDao } from '../data/HabitDao';
import { DeviceCapability } from '../common/utils/DeviceCapability';
import { timeText } from '../common/utils/DateUtil';

/**
 * "我的"页面：作者信息 / 设备信息 / 通知与振动设置 / 定位（动态权限）/ 清空数据
 */
@Entry
@Component
struct About {
  @State notifyOn: boolean = false;
  @State vibrateOn: boolean = true;
  @State place: string = '尚未获取位置';
  @State placeTime: string = '';
  @State devices: string[] = [];
  @State locating: boolean = false;

  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private toast(msg: string): void {
    this.getUIContext().getPromptAction().showToast({ message: msg });
  }

  aboutToAppear(): void {
    this.load();
  }

  async load(): Promise<void> {
    const ctx: common.UIAbilityContext = this.ctx();
    this.devices = DeviceCapability.deviceLines();
    this.vibrateOn = await AppPrefs.getBool(ctx, AppConstants.KEY_VIBRATE, true);
    this.notifyOn = await DeviceCapability.isNotificationEnabled();
    const place: string = await AppPrefs.getString(ctx, AppConstants.KEY_PLACE, '');
    if (place.length > 0) {
      this.place = place;
    }
    this.placeTime = await AppPrefs.getString(ctx, AppConstants.KEY_PLACE_TIME, '');
  }

  /** 通知提醒开关：打开时调用 requestEnableNotification（系统授权框） */
  async changeNotify(isOn: boolean): Promise<void> {
    const ctx: common.UIAbilityContext = this.ctx();
    if (!isOn) {
      this.notifyOn = false;
      await AppPrefs.setBool(ctx, AppConstants.KEY_NOTIFY, false);
      this.toast('已关闭应用内提醒');
      return;
    }
    try {
      await DeviceCapability.requestEnableNotification(ctx);
      this.notifyOn = true;
      await AppPrefs.setBool(ctx, AppConstants.KEY_NOTIFY, true);
      await DeviceCapability.publishReminder('小习惯 · 打卡提醒', '今天的习惯还没打卡？打开小习惯记录一下吧～');
      this.toast('已开启通知提醒');
    } catch (err) {
      console.error('HabitTrack requestEnableNotification failed: ' + JSON.stringify(err));
      this.notifyOn = false;
      this.toast('未获得通知权限');
    }
  }

  async changeVibrate(isOn: boolean): Promise<void> {
    this.vibrateOn = isOn;
    await AppPrefs.setBool(this.ctx(), AppConstants.KEY_VIBRATE, isOn);
  }

  /** 申请定位权限并读取当前位置（requestPermissionsFromUser 动态授权） */
  async locate(): Promise<void> {
    if (this.locating) {
      return;
    }
    this.locating = true;
    const ctx: common.UIAbilityContext = this.ctx();
    try {
      const granted: boolean = await DeviceCapability.requestLocationPermission(ctx);
      if (!granted) {
        this.place = '未授予定位权限';
        this.toast('需要定位权限才能记录打卡地点');
        this.locating = false;
        return;
      }
      this.place = '定位中…';
      const text: string = await DeviceCapability.getLocationText();
      this.place = text;
      this.placeTime = `更新于 ${timeText(Date.now())}`;
      await AppPrefs.setString(ctx, AppConstants.KEY_PLACE, text);
      await AppPrefs.setString(ctx, AppConstants.KEY_PLACE_TIME, this.placeTime);
      this.toast('定位成功');
    } catch (err) {
      console.error('HabitTrack locate failed: ' + JSON.stringify(err));
      this.place = '定位失败（设备可能未开启定位服务）';
      this.toast('定位失败');
    }
    this.locating = false;
  }

  /** 清空所有业务数据 */
  async clearData(): Promise<void> {
    const res = await this.getUIContext().getPromptAction().showDialog({
      title: '清空数据',
      message: '将删除所有习惯和打卡记录，确定吗？',
      buttons: [
        { text: '取消', color: '#8A9AAA' },
        { text: '清空', color: '#E8505B' }
      ]
    });
    if (res.index === 1) {
      await HabitDao.clearAll(this.ctx());
      this.toast('已清空所有数据');
    }
  }

  @Builder
  cardTitle(text: string) {
    Text(text)
      .fontSize(15)
      .fontWeight(FontWeight.Medium)
      .fontColor(AppConstants.COLOR_TEXT)
      .width('100%')
      .margin({ bottom: 10 })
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
        Text('我的').fontSize(18).fontWeight(FontWeight.Bold).fontColor(AppConstants.COLOR_TEXT)
        Blank()
        Text('　　').fontSize(16)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      Scroll() {
        Column() {
          // ---------- 作者 ----------
          Row() {
            Text('👤')
              .fontSize(30)
              .width(60)
              .height(60)
              .textAlign(TextAlign.Center)
              .borderRadius(30)
              .backgroundColor(0xFFE8F0FF)
            Column() {
              Text('25创新班何智腾')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppConstants.COLOR_TEXT)
              Text('学号 20254002008 · 华南师范大学 软件工程')
                .fontSize(12)
                .fontColor(AppConstants.COLOR_SUB)
                .margin({ top: 4 })
              Text(`小习惯 v${AppConstants.VERSION}`)
                .fontSize(12)
                .fontColor(AppConstants.COLOR_SUB)
                .margin({ top: 2 })
            }
            .alignItems(HorizontalAlign.Start)
            .margin({ left: 14 })
            .layoutWeight(1)
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(16)

          // ---------- 设备信息 ----------
          Column() {
            this.cardTitle('设备信息（deviceInfo）')
            ForEach(this.devices, (line: string) => {
              Text(line)
                .fontSize(14)
                .fontColor(0xFF33475B)
                .width('100%')
                .margin({ bottom: 6 })
            }, (line: string) => line)
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(16)
          .margin({ top: 12 })
          .alignItems(HorizontalAlign.Start)

          // ---------- 提醒与反馈 ----------
          Column() {
            this.cardTitle('提醒与反馈')
            Row() {
              Column() {
                Text('打卡提醒通知').fontSize(15).fontColor(AppConstants.COLOR_TEXT)
                Text('开启会弹出系统通知授权框，授权后发一条提醒')
                  .fontSize(12)
                  .fontColor(AppConstants.COLOR_SUB)
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Toggle({ type: ToggleType.Switch, isOn: this.notifyOn })
                .selectedColor(AppConstants.COLOR_PRIMARY)
                .onChange((isOn: boolean) => {
                  this.changeNotify(isOn);
                })
            }
            .width('100%')

            Divider().color(0xFFECEFF3).margin({ top: 12, bottom: 12 })

            Row() {
              Column() {
                Text('振动反馈').fontSize(15).fontColor(AppConstants.COLOR_TEXT)
                Text('打卡成功时振动一下（ohos.permission.VIBRATE）')
                  .fontSize(12)
                  .fontColor(AppConstants.COLOR_SUB)
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Toggle({ type: ToggleType.Switch, isOn: this.vibrateOn })
                .selectedColor(AppConstants.COLOR_PRIMARY)
                .onChange((isOn: boolean) => {
                  this.changeVibrate(isOn);
                })
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(16)
          .margin({ top: 12 })

          // ---------- 定位（动态权限） ----------
          Column() {
            this.cardTitle('打卡地点（动态权限）')
            Text(this.place)
              .fontSize(16)
              .fontColor(AppConstants.COLOR_TEXT)
              .width('100%')
            Text(this.placeTime.length > 0 ? this.placeTime : '首次点击会申请 ohos.permission.APPROXIMATELY_LOCATION')
              .fontSize(12)
              .fontColor(AppConstants.COLOR_SUB)
              .width('100%')
              .margin({ top: 4 })

            Button('获取当前位置')
              .type(ButtonType.Capsule)
              .width('100%')
              .height(42)
              .fontSize(15)
              .backgroundColor(0xFFE8F0FF)
              .fontColor(AppConstants.COLOR_PRIMARY)
              .margin({ top: 12 })
              .onClick(() => {
                this.locate();
              })
          }
          .width('100%')
          .padding(16)
          .backgroundColor(Color.White)
          .borderRadius(16)
          .margin({ top: 12 })
          .alignItems(HorizontalAlign.Start)

          // ---------- 数据管理 ----------
          Column() {
            this.cardTitle('数据管理')
            Button('清空所有数据')
              .type(ButtonType.Capsule)
              .width('100%')
              .height(44)
              .fontSize(15)
              .fontColor(AppConstants.COLOR_DANGER)
              .backgroundColor(0xFFFFEEEE)
              .onClick(() => {
                this.clearData();
              })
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
