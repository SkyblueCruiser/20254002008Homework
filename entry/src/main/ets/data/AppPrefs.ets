import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { AppConstants } from '../common/constants/AppConstants';

/**
 * 首选项（Preferences）封装：存轻量设置项
 * 通知开关 / 振动开关 / 上次定位结果
 */
export class AppPrefs {
  private static async store(ctx: common.UIAbilityContext): Promise<preferences.Preferences> {
    return await preferences.getPreferences(ctx, AppConstants.PREFS_NAME);
  }

  static async getBool(ctx: common.UIAbilityContext, key: string, defValue: boolean): Promise<boolean> {
    const store: preferences.Preferences = await AppPrefs.store(ctx);
    const value = await store.get(key, defValue);
    return value as boolean;
  }

  static async setBool(ctx: common.UIAbilityContext, key: string, value: boolean): Promise<void> {
    const store: preferences.Preferences = await AppPrefs.store(ctx);
    await store.put(key, value);
    await store.flush();
  }

  static async getString(ctx: common.UIAbilityContext, key: string, defValue: string): Promise<string> {
    const store: preferences.Preferences = await AppPrefs.store(ctx);
    const value = await store.get(key, defValue);
    return value as string;
  }

  static async setString(ctx: common.UIAbilityContext, key: string, value: string): Promise<void> {
    const store: preferences.Preferences = await AppPrefs.store(ctx);
    await store.put(key, value);
    await store.flush();
  }
}
