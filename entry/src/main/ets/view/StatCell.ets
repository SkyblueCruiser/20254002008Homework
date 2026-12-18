import { AppConstants } from '../common/constants/AppConstants';

/**
 * 单个统计数字卡片（详情页 / 统计页共用）
 * 用 @Prop 接收数值：父组件异步加载完数据后，这里会跟着刷新
 */
@Component
export struct StatCell {
  @Prop title: string = '';
  @Prop value: string = '';
  @Prop color: number = AppConstants.COLOR_PRIMARY;

  build() {
    Column() {
      Text(this.value)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.color)
      Text(this.title)
        .fontSize(12)
        .fontColor(AppConstants.COLOR_SUB)
        .margin({ top: 4 })
    }
    .layoutWeight(1)
    .padding({ top: 12, bottom: 12 })
    .backgroundColor(Color.White)
    .borderRadius(14)
    .alignItems(HorizontalAlign.Center)
  }
}
