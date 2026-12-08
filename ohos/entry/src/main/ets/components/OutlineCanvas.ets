import { ScreenGeometryModel } from '../core/ScreenGeometry';

@Component
export struct OutlineCanvas {
  @Prop @Watch('redraw') geometry: ScreenGeometryModel;
  @Prop @Watch('redraw') lineColorHex: string = '#FFFFFF';
  @Prop @Watch('redraw') lineWidthPx: number = 2;
  @Prop @Watch('redraw') insetOffsetPx: number = 0;
  @Prop @Watch('redraw') cornerRadiusPx: number = 96;
  @Prop @Watch('redraw') showOutline: boolean = true;
  @Prop @Watch('redraw') showCenterAxis: boolean = false;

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
    if (!this.showOutline) {
      return;
    }

    const dpr = Math.max(this.geometry.densityPixels, 1);
    const strokeVp = Math.max(this.lineWidthPx, 1) / dpr;
    const insetVp = Math.max(this.insetOffsetPx, 0) / dpr + strokeVp / 2;
    const radiusVp = Math.max(0, this.cornerRadiusPx / dpr - insetVp);

    this.ctx.strokeStyle = this.lineColorHex;
    this.ctx.lineWidth = strokeVp;

    // 1. 屏幕外圈圆角轮廓
    this.drawRoundedRect(insetVp, insetVp, w - insetVp * 2, h - insetVp * 2, radiusVp);

    // 2. 可选中心对齐十字虚线（适合无黑边全透明膜 / 水凝膜居中对齐）
    if (this.showCenterAxis) {
      this.ctx.save();
      this.ctx.strokeStyle = this.lineColorHex;
      this.ctx.globalAlpha = 0.34;
      this.ctx.lineWidth = 1 / dpr;
      this.ctx.setLineDash([6, 6]);
      this.ctx.beginPath();
      this.ctx.moveTo(w / 2, 0);
      this.ctx.lineTo(w / 2, h);
      this.ctx.moveTo(0, h / 2);
      this.ctx.lineTo(w, h / 2);
      this.ctx.stroke();
      this.ctx.restore();
    }

    // 3. 顶部挖孔 / 药丸轮廓（基于 display.getCutoutInfo）
    for (const r of this.geometry.cutoutRects) {
      const rx = r.left / dpr;
      const ry = r.top / dpr;
      const rw = r.width / dpr;
      const rh = r.height / dpr;
      const cr = Math.min(rw, rh) / 2;
      this.drawRoundedRect(rx, ry, rw, rh, cr);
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
    Canvas(this.ctx)
      .width('100%')
      .height('100%')
      .backgroundColor('#000000')
      .hitTestBehavior(HitTestMode.None)
      .onReady(() => {
        this.redraw();
      })
      .onAreaChange(() => {
        this.redraw();
      })
  }
}
