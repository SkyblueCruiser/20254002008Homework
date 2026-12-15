/**
 * 习惯模型，对应数据库表 habit
 */
export class Habit {
  id: number = 0;
  /** 习惯名称（唯一） */
  name: string = '';
  /** 图标（emoji） */
  icon: string = '⭐';
  /** 主题色（ARGB） */
  color: number = 0xFF4C8DFF;
  /** 封面图片 URI（来自相册，可空） */
  cover: string = '';
  /** 创建时间（毫秒时间戳） */
  createdAt: number = 0;
}
