import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { vibrator } from '@kit.SensorServiceKit';
import { geoLocationManager } from '@kit.LocationKit';
import { deviceInfo } from '@kit.BasicServicesKit';

/**
 * 设备原生能力封装：
 *   1. 定位：ohos.permission.APPROXIMATELY_LOCATION 属 user_grant，用 requestPermissionsFromUser 动态申请
 *   2. 通知：requestEnableNotification 弹系统授权框，开启后 publish 一条提醒
 *   3. 振动：ohos.permission.VIBRATE（system_grant）打卡成功时给触感反馈
 *   4. 设备信息：deviceInfo 读取品牌/型号/系统版本
 */

const LOCATION_PERMISSIONS: Array<Permissions> = ['ohos.permission.APPROXIMATELY_LOCATION'];

export class DeviceCapability {
  /** 动态申请定位权限（首次调用会弹系统授权框） */
  static async requestLocationPermission(ctx: common.UIAbilityContext): Promise<boolean> {
    const atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
    const result = await atManager.requestPermissionsFromUser(ctx, LOCATION_PERMISSIONS);
    return result.authResults.length > 0 && result.authResults[0] === 0;
  }

  /** 读取一次当前位置，返回可读文本 */
  static async getLocationText(): Promise<string> {
    const loc: geoLocationManager.Location = await geoLocationManager.getCurrentLocation();
    return `纬度 ${loc.latitude.toFixed(4)}，经度 ${loc.longitude.toFixed(4)}`;
  }

  /** 振动反馈 */
  static vibrate(duration: number = 25): void {
    try {
      const effect: vibrator.VibrateTime = { type: 'time', duration: duration };
      const attribute: vibrator.VibrateAttribute = { id: 0, usage: 'touch' };
      vibrator.startVibration(effect, attribute).catch((err: Error) => {
        console.error('HabitTrack vibrate failed: ' + JSON.stringify(err));
      });
    } catch (err) {
      console.error('HabitTrack vibrate error: ' + JSON.stringify(err));
    }
  }

  /** 当前应用是否已开启通知 */
  static async isNotificationEnabled(): Promise<boolean> {
    try {
      return await notificationManager.isNotificationEnabled();
    } catch (err) {
      console.error('HabitTrack isNotificationEnabled failed: ' + JSON.stringify(err));
      return false;
    }
  }

  /** 请求开启通知（会弹系统授权框） */
  static async requestEnableNotification(ctx: common.UIAbilityContext): Promise<void> {
    await notificationManager.requestEnableNotification(ctx);
  }

  /** 发送一条今日打卡提醒通知 */
  static async publishReminder(title: string, text: string): Promise<void> {
    const request: notificationManager.NotificationRequest = {
      id: 1001,
      content: {
        notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
        normal: {
          title: title,
          text: text,
          additionalText: '小习惯'
        }
      }
    };
    await notificationManager.publish(request);
  }

  /** 设备信息（键值对列表） */
  static deviceLines(): string[] {
    return [
      `设备类型：${deviceInfo.deviceType}`,
      `品牌：${deviceInfo.brand}`,
      `产品型号：${deviceInfo.productModel}`,
      `系统版本：${deviceInfo.osFullName}`,
      `API 版本：${deviceInfo.sdkApiVersion}`
    ];
  }
}
