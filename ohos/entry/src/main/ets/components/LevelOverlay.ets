@Component
export struct LevelOverlay {
  @Prop rollDeg: number = 0;
  @Prop pitchDeg: number = 0;
  @Prop isLevel: boolean = false;
  @Prop overlayOpacity: number = 1.0;

  build() {
    Column({ space: 10 }) {
      Stack({ alignContent: Alignment.Center }) {
        Circle({ width: 112, height: 112 })
          .fill(Color.Transparent)
          .stroke(this.isLevel ? '#7022FF88' : '#70FFFFFF')
          .strokeWidth(1)

        Circle({ width: 18, height: 18 })
          .fill(Color.Transparent)
          .stroke(this.isLevel ? '#22FF88' : '#CCFFFFFF')
          .strokeWidth(1.2)

        Row()
          .width(134)
          .height(1)
          .backgroundColor(this.isLevel ? '#5522FF88' : '#55FFFFFF')

        Column()
          .width(1)
          .height(134)
          .backgroundColor(this.isLevel ? '#5522FF88' : '#55FFFFFF')

        Circle({ width: 12, height: 12 })
          .fill(this.isLevel ? '#22FF88' : '#FFFFFF')
          .translate({
            x: Math.max(-1, Math.min(1, this.rollDeg / 15)) * 40,
            y: Math.max(-1, Math.min(1, -this.pitchDeg / 15)) * 40
          })
      }
      .width(140)
      .height(140)

      Text(this.isLevel ? '已水平 · 0.0°' : `${Math.hypot(this.rollDeg, this.pitchDeg).toFixed(1)}°`)
        .fontSize(12)
        .fontColor(this.isLevel ? '#22FF88' : '#CCFFFFFF')
        .padding({ left: 10, right: 10, top: 4, bottom: 4 })
        .backgroundColor('#8C000000')
        .borderRadius(12)
    }
    .opacity(this.overlayOpacity)
    .hitTestBehavior(HitTestMode.None)
  }
}
