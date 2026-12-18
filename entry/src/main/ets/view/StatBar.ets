/**
 * 统计页：单个习惯的排行条（图标 + 名称 + 次数 + 进度条）
 */
@Component
export struct StatBar {
  @Prop title: string = '';
  @Prop emoji: string = '';
  @Prop value: number = 0;
  @Prop max: number = 1;
  @Prop color: number = 0xFF4C8DFF;

  build() {
    Column() {
      Row() {
        Text(this.emoji).fontSize(18)
        Text(this.title).fontSize(15).fontColor(0xFF1F2D3D).margin({ left: 8 })
        Blank()
        Text(`${this.value} 次`).fontSize(13).fontColor(0xFF8A9AAA)
      }
      .width('100%')

      Progress({ value: this.value, total: this.max <= 0 ? 1 : this.max, type: ProgressType.Linear })
        .width('100%')
        .color(this.color)
        .margin({ top: 6 })
    }
    .width('100%')
    .margin({ bottom: 14 })
  }
}
