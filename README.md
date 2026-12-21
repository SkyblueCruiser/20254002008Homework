# 小习惯 · 习惯打卡（HarmonyOS 期末大作业）

> 每天进步一点点 —— 一款基于 HarmonyOS ArkTS / ArkUI 的每日习惯打卡应用

- **作者**：25 创新班 何智腾
- **学号**：20254002008
- **学校 / 专业**：华南师范大学 · 软件工程
- **应用包名**：`com.scnu.habittrack`
- **开发环境**：DevEco Studio 6.1 / HarmonyOS SDK（API 20），Stage 模型

---

## 一、功能简介

| 页面 | 文件 | 主要功能 |
| --- | --- | --- |
| 今日打卡（首页） | `pages/Index.ets` | 今日日期与进度条、习惯列表（连续天数 / 累计次数 / 今日打卡状态）、一键打卡与取消、振动反馈、入口跳转 |
| 新建习惯 | `pages/AddHabit.ets` | 名称输入与校验（必填、≤20 字、不可重名）、12 个图标与 8 种主题色选择、从系统相册选封面（PhotoViewPicker） |
| 习惯详情 | `pages/Detail.ets` | 连续天数 / 累计次数 / 今日状态、最近 7 天打卡点阵、最近 10 条打卡记录、删除习惯（确认弹窗 + 级联删除） |
| 数据统计 | `pages/Stats.ets` | 习惯总数 / 累计打卡 / 最长连续 / 今日完成率、近 7 天打卡趋势柱状图、习惯累计次数排行 |
| 我的 | `pages/About.ets` | 作者信息、设备信息（deviceInfo）、通知提醒开关（动态权限）、振动开关、定位（动态权限）、清空数据 |

## 二、界面截图

| 今日打卡 | 新建习惯 | 习惯详情 |
| --- | --- | --- |
| ![首页](docs/screenshots/home.png) | ![新建](docs/screenshots/add.png) | ![详情](docs/screenshots/detail.png) |

| 数据统计 | 我的（设备能力） | 动态权限申请 |
| --- | --- | --- |
| ![统计](docs/screenshots/stats.png) | ![我的](docs/screenshots/about.png) | ![权限](docs/screenshots/permission.png) |

## 三、技术方案

### 1. 分层架构

```
entry/src/main/ets
├── entryability/EntryAbility.ets        # 入口 Ability：仅做窗口与页面装载
├── model/                               # 数据模型与纯函数（不依赖 UI / 数据库）
│   ├── Habit.ets                        #   习惯实体
│   ├── CheckInRecord.ets                #   打卡记录实体
│   └── StatsModel.ets                   #   HabitStat / DayCount / Overview + calcStreak / percent
├── data/                                # 数据访问层
│   ├── HabitDao.ets                     #   RdbStore 单例 + 两张表的 CRUD 与聚合查询
│   └── AppPrefs.ets                     #   Preferences 轻量设置（振动开关、通知开关、上次定位）
├── common/
│   ├── constants/AppConstants.ets       #   常量：表名、键名、图标、颜色
│   └── utils/
│       ├── DateUtil.ets                 #   日期键 / 最近 N 天 / 星期 / 时间格式化
│       └── DeviceCapability.ets         #   设备能力封装（振动、通知、定位、deviceInfo）
├── view/                                # 自定义复用组件
│   ├── StatCell.ets                     #   统计数字卡片（@Prop）
│   ├── StatBar.ets                      #   排行条
│   └── DayBar.ets                       #   趋势柱
└── pages/                               # 5 个页面
```

### 2. 数据持久化（关系型数据库 Rdb）

- 数据库文件：`habittrack.db`（应用沙箱 `el2/database/.../rdb` 下），`relationalStore.getRdbStore` 懒加载单例。
- 两张表：

```sql
CREATE TABLE IF NOT EXISTS habit (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE,
  icon TEXT NOT NULL,
  color INTEGER NOT NULL,
  cover TEXT DEFAULT '',
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS check_in (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  habit_id INTEGER NOT NULL,
  date TEXT NOT NULL,            -- 'YYYY-MM-DD'
  ts INTEGER NOT NULL,
  UNIQUE(habit_id, date)         -- 同一习惯同一天只能打一次卡
);
```

- 打卡使用 `INSERT OR IGNORE`，天然幂等；删除习惯时同时删除其打卡记录。
- 统计页**不额外存统计表**，全部由 `check_in` 实时聚合（`GROUP BY date` 取近 7 天趋势、逐习惯取日期数组计算连续天数）。
- 轻量设置（振动开关、通知开关、上次定位）存 `Preferences`。

### 3. 设备能力与动态权限

| 能力 | Kit / API | 权限 | 授权方式 |
| --- | --- | --- | --- |
| 定位 | `@kit.LocationKit` `geoLocationManager.getCurrentLocation()` | `ohos.permission.APPROXIMATELY_LOCATION`（user_grant） | `abilityAccessCtrl.createAtManager().requestPermissionsFromUser()` 动态申请；`module.json5` 配置 `reason` 与 `usedScene` |
| 通知 | `@kit.NotificationKit` `requestEnableNotification` / `publish` | 通知授权（系统弹窗） | 用户在"我的"打开开关时弹窗授权；`isNotificationEnabled()` 查询状态；授权后发布一条基础文本通知 |
| 振动 | `@kit.SensorServiceKit` `vibrator.startVibration()` | `ohos.permission.VIBRATE`（system_grant） | 安装即授予；打卡成功触发 25ms 触感反馈 |
| 图片选择 | `@kit.MediaLibraryKit` `PhotoViewPicker` | 无需存储权限 | 系统图片选择器，仅返回用户选中的图片 URI |
| 设备信息 | `@kit.BasicServicesKit` `deviceInfo` | 无 | 读取设备类型、品牌、产品型号、系统版本、API 版本 |

## 四、运行方式

1. 用 **DevEco Studio 6.1** 打开本工程目录，等待 Sync 完成；
2. 选择模拟器（`MyPhone`，HarmonyOS 6.1.1 / API 24）或真机，点击 **Run `entry`**；
3. 首次打开"我的 → 获取当前位置"与"提醒开关"时会弹出系统权限对话框，允许后即可看到结果。

命令行编译（可选）：

```bash
set NODE_HOME=D:\Huawei\DevEco Studio\tools\node
set DEVECO_SDK_HOME=D:\Huawei\DevEco Studio\sdk
"D:\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw" --mode module -p product=default assembleHap --no-daemon
```

## 五、Git 提交记录

**远程仓库**：<https://github.com/SkyblueCruiser/20254002008Homework>

仓库按功能分层逐步提交，共 7 次提交：

1. `chore` 初始化工程骨架与构建配置
2. `feat` 数据模型与关系型数据库访问层
3. `feat` 设备能力封装与首选项存储
4. `feat` 打卡首页、新建习惯页与习惯详情页
5. `feat` 数据统计页、我的页面与统计展示组件
6. `docs` 添加 README 与界面截图
7. `docs` 补充远程仓库链接

推送命令：

```bash
git remote add origin https://github.com/SkyblueCruiser/20254002008Homework.git
git push -u origin main
```

## 六、已知说明

- 模拟器未开启定位服务，授权后 `getCurrentLocation()` 会失败，页面已做友好提示（"定位失败（设备可能未开启定位服务）"）；真机/开启定位服务后可返回经纬度。
- 封面图片保存的是 PhotoViewPicker 返回的媒体 URI，若需要在卸载重装后仍显示，可将图片复制到应用沙箱再保存路径。
