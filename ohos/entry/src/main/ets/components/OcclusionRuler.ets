import { ScreenGeometryModel, ScreenGeometryProvider } from '../core/ScreenGeometry';

interface RulerBand {
  px: number;
  color: string;
}

const RULER_BANDS: RulerBand[] = [
  { px: 1, color: '#22FF88' },
  { px: 2, color: '#38BDF8' },
  { px: 4, color: '#FBBF24' },
  { px: 6, color: '#FB923C' },
  { px: 8, color: '#F87171' }
];

@Component
export struct OcclusionRuler {
  @Prop @Watch('redraw') geometry: ScreenGeometryModel;
  @Prop @Watch('redraw') cornerRadiusPx: number = 96;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private redraw(): void {
    const w = this.ctx.width;
    const h = this.ctx.height;
    if (w <= 0 || h <= 0) {
      return;
    }

    this.ctx.fillStyle = '#000000';
    this.ctx.fillRect(0, 0, w, h);

    const dpr = Math.max(this.geometry.densityPixels, 1);
    const onePxVp = 1 / dpr;

    for (const band of RULER_BANDS) {
      const depthPx = band.px === 1 ? 0 : band.px;
      const insetVp = (depthPx + 0.5) / dpr;
      const radiusVp = Math.max(0, this.cornerRadiusPx / dpr - insetVp);

      this.ctx.strokeStyle = band.color;
      this.ctx.lineWidth = onePxVp;
      this.drawRoundedRect(insetVp, insetVp, w - insetVp * 2, h - insetVp * 2, radiusVp);
    }
  }

  private drawRoundedRect(x: number, y: number, w: number, h: number, r: number): void {
    const radius = Math.min(r, w / 2, h / 2);
    this.ctx.beginPath();
    this.ctx.moveTo(x + radius, y);
    this.ctx.lineTo(x + w - radius, y);
    this.ctx.arcTo(x + w, y, x + w, y + radius, radius);
    this.ctx.lineTo(x + w, y + h - radius);
    this.ctx.arcTo(x + w, y + h, x + w - radius, y + h, radius);
    this.ctx.lineTo(x + radius, y + h);
    this.ctx.arcTo(x, y + h, x, y + h - radius, radius);
    this.ctx.lineTo(x, y + radius);
    this.ctx.arcTo(x, y, x + radius, y, radius);
    this.ctx.closePath();
    this.ctx.stroke();
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Canvas(this.ctx)
        .width('100%')
        .height('100%')
        .onReady(() => this.redraw())

      Column({ space: 12 }) {
        Text('贴后挡屏验收标尺')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')

        Text(`${this.geometry.widthPx} × ${this.geometry.heightPx} px · ${Math.round(this.geometry.ppi)} PPI`)
          .fontSize(12)
          .fontColor('#8CFFFFFF')

        Column({ space: 10 }) {
          ForEach(RULER_BANDS, (band: RulerBand) => {
            Row({ space: 12 }) {
              Row()
                .width(24)
                .height(3)
                .backgroundColor(band.color)
                .borderRadius(2)

              Text(`${band.px} px`)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
                .width(44)

              Text(`≈ ${ScreenGeometryProvider.millimeters(band.px, this.geometry.ppi).toFixed(2)} mm`)
                .fontSize(14)
                .fontColor('#CCFFFFFF')

              Blank()

              if (band.px === 1) {
                Text('可见 = 零挡屏')
                  .fontSize(11)
                  .fontColor(band.color)
              }
            }
            .width('100%')
          })
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#12FFFFFF')
        .borderRadius(16)
        .border({ width: 0.8, color: '#22FFFFFF' })
      }
      .padding({ left: 28, right: 28 })
    }
    .width('100%')
    .height('100%')
  }
}
