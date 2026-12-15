import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Habit } from '../model/Habit';
import { CheckInRecord } from '../model/CheckInRecord';
import { DayCount } from '../model/StatsModel';
import { AppConstants } from '../common/constants/AppConstants';

/**
 * 数据访问层（DAO）：所有和数据库打交道的代码都在这里
 *
 * 存储选型：关系型数据库 relationalStore（SQLite）
 *   habit   —— 习惯表（名称唯一）
 *   check_in —— 打卡记录表（(habit_id, date) 唯一，保证一天只打一次）
 * 数据落在应用沙箱的 habittrack.db 中，应用重启后不丢失。
 */

const DB_CONFIG: relationalStore.StoreConfig = {
  name: AppConstants.DB_NAME,
  securityLevel: relationalStore.SecurityLevel.S1
};

const SQL_CREATE_HABIT: string =
  'CREATE TABLE IF NOT EXISTS habit (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'name TEXT NOT NULL UNIQUE, ' +
    'icon TEXT NOT NULL, ' +
    'color INTEGER NOT NULL, ' +
    'cover TEXT DEFAULT \'\', ' +
    'created_at INTEGER NOT NULL)';

const SQL_CREATE_CHECKIN: string =
  'CREATE TABLE IF NOT EXISTS check_in (' +
    'id INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'habit_id INTEGER NOT NULL, ' +
    'date TEXT NOT NULL, ' +
    'ts INTEGER NOT NULL, ' +
    'UNIQUE(habit_id, date))';

const SQL_SELECT_HABIT: string =
  'SELECT id, name, icon, color, cover, created_at FROM habit ';

export class HabitDao {
  private static store: relationalStore.RdbStore | null = null;

  /** 懒加载数据库；首次访问时建表，之后复用同一连接（进程内单例） */
  private static async db(ctx: common.UIAbilityContext): Promise<relationalStore.RdbStore> {
    if (HabitDao.store !== null) {
      return HabitDao.store;
    }
    const rdb: relationalStore.RdbStore = await relationalStore.getRdbStore(ctx, DB_CONFIG);
    await rdb.executeSql(SQL_CREATE_HABIT);
    await rdb.executeSql(SQL_CREATE_CHECKIN);
    HabitDao.store = rdb;
    return rdb;
  }

  private static readHabit(rs: relationalStore.ResultSet): Habit {
    const h: Habit = new Habit();
    h.id = rs.getLong(rs.getColumnIndex('id'));
    h.name = rs.getString(rs.getColumnIndex('name'));
    h.icon = rs.getString(rs.getColumnIndex('icon'));
    h.color = rs.getLong(rs.getColumnIndex('color'));
    h.cover = rs.getString(rs.getColumnIndex('cover'));
    h.createdAt = rs.getLong(rs.getColumnIndex('created_at'));
    return h;
  }

  private static async countOf(ctx: common.UIAbilityContext, sql: string,
    args: Array<relationalStore.ValueType>): Promise<number> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    const rs: relationalStore.ResultSet = await rdb.querySql(sql, args);
    let n: number = 0;
    try {
      if (rs.goToNextRow()) {
        n = rs.getLong(rs.getColumnIndex('c'));
      }
    } finally {
      rs.close();
    }
    return n;
  }

  /** 新增习惯，返回新行 id */
  static async addHabit(ctx: common.UIAbilityContext, name: string, icon: string, color: number,
    cover: string): Promise<number> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    const bucket: relationalStore.ValuesBucket = {
      'name': name,
      'icon': icon,
      'color': color,
      'cover': cover,
      'created_at': Date.now()
    };
    return await rdb.insert(AppConstants.TABLE_HABIT, bucket);
  }

  /** 全部习惯（按创建时间先后） */
  static async listHabits(ctx: common.UIAbilityContext): Promise<Habit[]> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    const list: Habit[] = [];
    const rs: relationalStore.ResultSet = await rdb.querySql(SQL_SELECT_HABIT + 'ORDER BY created_at ASC, id ASC');
    try {
      while (rs.goToNextRow()) {
        list.push(HabitDao.readHabit(rs));
      }
    } finally {
      rs.close();
    }
    return list;
  }

  static async getHabit(ctx: common.UIAbilityContext, id: number): Promise<Habit | null> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    const rs: relationalStore.ResultSet = await rdb.querySql(SQL_SELECT_HABIT + 'WHERE id = ?', [id]);
    let habit: Habit | null = null;
    try {
      if (rs.goToNextRow()) {
        habit = HabitDao.readHabit(rs);
      }
    } finally {
      rs.close();
    }
    return habit;
  }

  /** 删除习惯（连同它的打卡记录一起删） */
  static async deleteHabit(ctx: common.UIAbilityContext, id: number): Promise<void> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    await rdb.executeSql('DELETE FROM check_in WHERE habit_id = ?', [id]);
    await rdb.executeSql('DELETE FROM habit WHERE id = ?', [id]);
  }

  /** 清空所有业务数据（习惯 + 打卡记录） */
  static async clearAll(ctx: common.UIAbilityContext): Promise<void> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    await rdb.executeSql('DELETE FROM check_in');
    await rdb.executeSql('DELETE FROM habit');
  }

  /** 打卡：INSERT OR IGNORE 天然防重复 */
  static async checkIn(ctx: common.UIAbilityContext, habitId: number, date: string): Promise<void> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    await rdb.executeSql(
      'INSERT OR IGNORE INTO check_in(habit_id, date, ts) VALUES (?, ?, ?)',
      [habitId, date, Date.now()]);
  }

  /** 取消今日打卡 */
  static async cancelCheckIn(ctx: common.UIAbilityContext, habitId: number, date: string): Promise<void> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    await rdb.executeSql('DELETE FROM check_in WHERE habit_id = ? AND date = ?', [habitId, date]);
  }

  /** 某个习惯的全部打卡日期（倒序） */
  static async datesOfHabit(ctx: common.UIAbilityContext, habitId: number): Promise<string[]> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    const list: string[] = [];
    const rs: relationalStore.ResultSet = await rdb.querySql(
      'SELECT date FROM check_in WHERE habit_id = ? ORDER BY date DESC', [habitId]);
    try {
      while (rs.goToNextRow()) {
        list.push(rs.getString(rs.getColumnIndex('date')));
      }
    } finally {
      rs.close();
    }
    return list;
  }

  /** 某个习惯最近的打卡记录 */
  static async recordsOfHabit(ctx: common.UIAbilityContext, habitId: number,
    limit: number): Promise<CheckInRecord[]> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    const list: CheckInRecord[] = [];
    const rs: relationalStore.ResultSet = await rdb.querySql(
      'SELECT id, habit_id, date, ts FROM check_in WHERE habit_id = ? ORDER BY ts DESC LIMIT ?',
      [habitId, limit]);
    try {
      while (rs.goToNextRow()) {
        const r: CheckInRecord = new CheckInRecord();
        r.id = rs.getLong(rs.getColumnIndex('id'));
        r.habitId = rs.getLong(rs.getColumnIndex('habit_id'));
        r.date = rs.getString(rs.getColumnIndex('date'));
        r.timestamp = rs.getLong(rs.getColumnIndex('ts'));
        list.push(r);
      }
    } finally {
      rs.close();
    }
    return list;
  }

  /** 累计打卡总次数 */
  static async totalCheckIns(ctx: common.UIAbilityContext): Promise<number> {
    return await HabitDao.countOf(ctx, 'SELECT COUNT(*) AS c FROM check_in', []);
  }

  /** 从某天起，每天的打卡总次数（用于近 7 天趋势图） */
  static async countsSince(ctx: common.UIAbilityContext, fromDate: string): Promise<DayCount[]> {
    const rdb: relationalStore.RdbStore = await HabitDao.db(ctx);
    const list: DayCount[] = [];
    const rs: relationalStore.ResultSet = await rdb.querySql(
      'SELECT date, COUNT(*) AS c FROM check_in WHERE date >= ? GROUP BY date ORDER BY date ASC', [fromDate]);
    try {
      while (rs.goToNextRow()) {
        const d: DayCount = new DayCount();
        d.date = rs.getString(rs.getColumnIndex('date'));
        d.count = rs.getLong(rs.getColumnIndex('c'));
        list.push(d);
      }
    } finally {
      rs.close();
    }
    return list;
  }
}
