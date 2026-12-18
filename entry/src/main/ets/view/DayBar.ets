/**
 * 统计页：近 7 天趋势的一根柱
 */
@Component
export struct DayBar {
  @Prop label: string = '';
  @Prop count: number = 0;
  @Prop maxCount: number = 1;
  @Prop isToday: boolean = false;

  private barHeight(): number {
    if (this.count <= 0) {
      return 6;
    }
    const base: number = this.maxCount <= 0 ? 1 : this.maxCount;
    return 10 + Math.round(this.count * 70 / base);
  }

  build() {
    Column() {
      Text(this.count > 0 ? `${this.count}` : '')
        .fontSize(10)
        .fontColor(0xFF8A9AAA)
        .height(14)

      Column()
        .width(18)
        .height(this.barHeight())
        .borderRadius(6)
        .backgroundColor(this.count > 0 ? (this.isToday ? 0xFF4C8DFF : 0xFF9EC1FF) : 0xFFE3EAF2)

      Text(this.label)
        .fontSize(12)
        .fontColor(this.isToday ? 0xFF4C8DFF : 0xFF8A9AAA)
        .margin({ top: 4 })
    }
    .alignItems(HorizontalAlign.Center)
    .justifyContent(FlexAlign.End)
  }
}
