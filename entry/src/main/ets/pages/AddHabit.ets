import { common } from '@kit.AbilityKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { AppConstants } from '../common/constants/AppConstants';
import { Habit } from '../model/Habit';
import { HabitDao } from '../data/HabitDao';

/**
 * 新建习惯页
 *  - 名称输入（必填、最长 20 字、不可重名）
 *  - 图标（emoji）与主题色选择
 *  - 从系统相册选一张封面（可选）
 *  - 保存后写入数据库并返回首页
 */
@Entry
@Component
struct AddHabit {
  @State name: string = '';
  @State icon: string = AppConstants.ICONS[0];
  @State color: number = AppConstants.COLORS[0];
  @State cover: string = '';
  @State saving: boolean = false;

  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private toast(msg: string): void {
    this.getUIContext().getPromptAction().showToast({ message: msg });
  }

  /** 从系统相册选封面（PhotoViewPicker，不需要存储权限） */
  async pickCover(): Promise<void> {
    try {
      const picker: photoAccessHelper.PhotoViewPicker = new photoAccessHelper.PhotoViewPicker();
      const result = await picker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      });
      if (result.photoUris.length > 0) {
        this.cover = result.photoUris[0];
      }
    } catch (err) {
      console.error('HabitTrack pickCover failed: ' + JSON.stringify(err));
    }
  }

  /** 保存：校验 → 查重 → 写库 → 返回 */
  async save(): Promise<void> {
    const name: string = this.name.trim();
    if (name.length === 0) {
      this.toast('请先填写习惯名称');
      return;
    }
    if (name.length > 20) {
      this.toast('名称最多 20 个字');
      return;
    }
    if (this.saving) {
      return;
    }
    this.saving = true;
    try {
      const ctx: common.UIAbilityContext = this.ctx();
      const habits: Habit[] = await HabitDao.listHabits(ctx);
      for (let i = 0; i < habits.length; i++) {
        if (habits[i].name === name) {
          this.saving = false;
          this.toast(`已经有叫「${name}」的习惯了`);
          return;
        }
      }
      await HabitDao.addHabit(ctx, name, this.icon, this.color, this.cover);
      this.toast('已添加');
      this.getUIContext().getRouter().back();
    } catch (err) {
      console.error('HabitTrack addHabit failed: ' + JSON.stringify(err));
      this.saving = false;
      this.toast('保存失败，请重试');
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
        Text('新建习惯').fontSize(18).fontWeight(FontWeight.Bold).fontColor(AppConstants.COLOR_TEXT)
        Blank()
        Text('　　').fontSize(16)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 8 })

      Scroll() {
        Column() {
          // 名称
          Column() {
            Text('习惯名称').fontSize(14).fontColor(AppConstants.COLOR_SUB).width('100%')
            TextInput({ text: this.name, placeholder: '例如：每天阅读 20 分钟' })
              .height(46)
              .borderRadius(10)
              .backgroundColor(0xFFF2F5F8)
              .margin({ top: 8 })
              .maxLength(40)
              .onChange((value: string) => {
                this.name = value;
              })
          }
          .width('100%')

          // 图标
          Text('选择图标').fontSize(14).fontColor(AppConstants.COLOR_SUB).width('100%').margin({ top: 18 })
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(AppConstants.ICONS, (item: string) => {
              Text(item)
                .fontSize(24)
                .width(48)
                .height(48)
                .textAlign(TextAlign.Center)
                .borderRadius(12)
                .backgroundColor(item === this.icon ? 0xFFE8F0FF : 0xFFF2F5F8)
                .border({ width: item === this.icon ? 2 : 0, color: AppConstants.COLOR_PRIMARY })
                .margin({ right: 8, bottom: 8 })
                .onClick(() => {
                  this.icon = item;
                })
            }, (item: string) => item)
          }
          .width('100%')
          .margin({ top: 8 })

          // 颜色
          Text('选择颜色').fontSize(14).fontColor(AppConstants.COLOR_SUB).width('100%').margin({ top: 10 })
          Row() {
            ForEach(AppConstants.COLORS, (item: number) => {
              Column()
                .width(28)
                .height(28)
                .borderRadius(14)
                .backgroundColor(item)
                .border({ width: item === this.color ? 3 : 0, color: 0xFF1F2D3D })
                .margin({ right: 10 })
                .onClick(() => {
                  this.color = item;
                })
            }, (item: number) => item.toString())
          }
          .width('100%')
          .margin({ top: 8 })

          // 封面
          Text('封面图片（可选）').fontSize(14).fontColor(AppConstants.COLOR_SUB).width('100%').margin({ top: 18 })
          Row() {
            if (this.cover.length > 0) {
              Image(this.cover)
                .width(72)
                .height(72)
                .borderRadius(12)
                .objectFit(ImageFit.Cover)
            } else {
              Column() {
                Text('＋').fontSize(26).fontColor(0xFFB0BEC5)
                Text('相册').fontSize(12).fontColor(0xFFB0BEC5)
              }
              .width(72)
              .height(72)
              .borderRadius(12)
              .backgroundColor(0xFFF2F5F8)
              .justifyContent(FlexAlign.Center)
            }

            Column() {
              Text(this.cover.length > 0 ? '点击更换封面' : '从相册选一张封面')
                .fontSize(15)
                .fontColor(AppConstants.COLOR_TEXT)
              Text('会调用系统图片选择器（PhotoViewPicker）')
                .fontSize(12)
                .fontColor(AppConstants.COLOR_SUB)
                .margin({ top: 4 })
            }
            .alignItems(HorizontalAlign.Start)
            .margin({ left: 12 })
            .layoutWeight(1)

            Text('选择')
              .fontSize(15)
              .fontColor(AppConstants.COLOR_PRIMARY)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .borderRadius(14)
              .backgroundColor(0xFFE8F0FF)
              .onClick(() => {
                this.pickCover();
              })
          }
          .width('100%')
          .margin({ top: 8 })

          // 保存按钮
          Button('保存习惯')
            .type(ButtonType.Capsule)
            .width('100%')
            .height(50)
            .fontSize(17)
            .backgroundColor(AppConstants.COLOR_PRIMARY)
            .margin({ top: 28, bottom: 24 })
            .onClick(() => {
              this.save();
            })
        }
        .width('100%')
        .padding({ left: 18, right: 18 })
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }
}
