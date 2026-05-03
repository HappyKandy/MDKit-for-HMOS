import { ColorScheme } from '../models/ui-models';

@Component
export struct AboutPanel {
  colors: ColorScheme = new ColorScheme();
  @Prop appLanguage: string = 'zh';
  onClose: () => void = () => {};

  private isZh(): boolean {
    return this.appLanguage === 'zh';
  }

  private text(zh: string, en: string): string {
    return this.isZh() ? zh : en;
  }

  private panelWidth(): number {
    return this.isZh() ? 620 : 560;
  }

  @Builder
  private chip(label: string, accent: string) {
    Text(label)
      .fontSize(11)
      .fontColor(accent)
      .fontFamily('monospace')
      .padding({ left: 8, right: 8, top: 5, bottom: 5 })
      .borderRadius(12)
      .backgroundColor(this.colors.hover)
      .margin({ right: 8, bottom: 8 })
  }

  @Builder
  private sectionCard(titleZh: string, titleEn: string, linesZh: string[], linesEn: string[], accent: string) {
    Column() {
      Text(this.text(titleZh, titleEn))
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.colors.foreground)
        .fontFamily(this.isZh() ? 'HarmonyOS Sans' : 'monospace')
        .width('100%')

      Text(this.isZh() ? titleEn : titleZh)
        .fontSize(11)
        .fontColor(accent)
        .fontFamily('monospace')
        .width('100%')
        .margin({ top: 4, bottom: 10 })

      ForEach(this.isZh() ? linesZh : linesEn, (line: string) => {
        Text('> ' + line)
          .fontSize(12)
          .fontColor(this.colors.foreground)
          .fontFamily(this.isZh() ? 'HarmonyOS Sans' : 'monospace')
          .width('100%')
          .margin({ bottom: 8 })
      }, (line: string) => line)
    }
    .width('100%')
    .padding(14)
    .backgroundColor(this.colors.hover)
    .borderRadius(10)
    .borderWidth({ left: 2 })
    .borderColor(accent)
    .margin({ bottom: 12 })
  }

  build() {
    Column() {
      Row() {
        Column() {
          Text('MDKit')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.colors.foreground)
            .fontFamily('monospace')
            .width('100%')

          Text(this.text('AI 技术文档与代码训练工作台', 'AI Technical Docs & Coding Workbench'))
            .fontSize(12)
            .fontColor('#58A6FF')
            .fontFamily('monospace')
            .width('100%')
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.text(
        '面向理工科学生、程序员与算法竞赛选手的 HarmonyOS AI 技术文档与代码训练工作台。',
        'A HarmonyOS AI workbench for technical writing, coding practice, and algorithm training.'
      ))
        .fontSize(13)
        .fontColor(this.colors.foreground)
        .fontFamily(this.isZh() ? 'HarmonyOS Sans' : 'monospace')
        .width('100%')
        .margin({ top: 14 })

      Text(this.text(
        '围绕技术笔记、代码草稿、算法训练、数学公式、PDF 导出与打印复习流程构建。',
        'Built for technical notes, code drafting, algorithm training, math-heavy writing, PDF export, and print-first review workflows.'
      ))
        .fontSize(12)
        .fontColor(this.colors.secondary)
        .fontFamily('monospace')
        .width('100%')
        .margin({ top: 8, bottom: 14 })

      Flex({ wrap: FlexWrap.Wrap }) {
        this.chip('Markdown', '#58A6FF')
        this.chip('Code', '#7EE787')
        this.chip('LaTeX', '#D2A8FF')
        this.chip('PDF', '#FFA657')
        this.chip('Print API', '#79C0FF')
        this.chip('AI Sidebar', '#FF7B72')
        this.chip(this.text('算法训练', 'Algorithm Training'), '#F2CC60')
      }
      .width('100%')
      .margin({ bottom: 8 })

      Scroll() {
        Column() {
          this.sectionCard(
            '技术文档工作台',
            'TECHNICAL DOCUMENT WORKBENCH',
            [
              'Markdown、代码、公式与资源内容可以在同一工作流中组织与输出。',
              '支持本地文件管理、多标签编辑、预览、PDF 导出与打印闭环。'
            ],
            [
              'Markdown, code, formulas, and assets live in one focused workflow.',
              'Local files, tabs, preview, PDF export, and printing are part of one loop.'
            ],
            '#58A6FF'
          )

          this.sectionCard(
            '程序员与算法选手取向',
            'BUILT FOR PROGRAMMERS & CONTESTANTS',
            [
              '界面风格接近 IDE，而不是普通笔记软件。',
              '适合整理题解、模板、复杂度分析、课程笔记与技术草稿。'
            ],
            [
              'The workspace feels closer to an IDE than to a generic note app.',
              'Designed for solutions, templates, complexity notes, lectures, and drafts.'
            ],
            '#7EE787'
          )

          this.sectionCard(
            'AI 原生升级方向',
            'AI-NATIVE UPGRADE PATH',
            [
              '后续将接入 AI 文档侧边栏、AI 编程助手与训练增强能力。',
              '目标不是聊天框，而是能理解上下文并直接写回文档与代码的智能层。'
            ],
            [
              'Upcoming layers include an AI doc sidebar, coding assistant, and training tools.',
              'The goal is not chat, but context-aware actions that write back into work.'
            ],
            '#FF7B72'
          )

          this.sectionCard(
            'HarmonyOS 生态能力',
            'HARMONYOS ECOSYSTEM FEATURES',
            [
              '已经接入 HarmonyOS 打印能力，强调导出后的真实复习与纸质输出。',
              '后续将继续推进小艺意图接入、多设备接续与云同步能力。'
            ],
            [
              'HarmonyOS printing is already integrated for real review and hard-copy output.',
              'Next steps include XiaoYi intents, device continuation, and cloud sync.'
            ],
            '#F2CC60'
          )
        }
      }
      .width('100%')
      .layoutWeight(1)
      .constraintSize({ minHeight: 260, maxHeight: 360 })
      .scrollBar(BarState.Auto)

      Divider()
        .color(this.colors.divider)
        .margin({ top: 14, bottom: 12 })

      Row() {
        Text(this.text(
          'workflow := 笔记 + 代码 + 公式 + 导出 + 打印 + AI',
          'workflow := notes + code + math + export + print + AI'
        ))
          .fontSize(11)
          .fontColor(this.colors.secondary)
          .fontFamily('monospace')
        Blank()
        Text(this.text('关闭', 'Close'))
          .fontSize(13)
          .fontColor(Color.White)
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .borderRadius(4)
          .backgroundColor(this.colors.accent)
          .onClick(this.onClose)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width(this.panelWidth())
    .constraintSize({ maxHeight: '88%' })
    .padding(18)
    .backgroundColor(this.colors.menuBg)
    .borderRadius(10)
    .borderWidth(1)
    .borderColor(this.colors.menuBorder)
  }
}
