import { display } from '@kit.ArkUI';

export interface CutoutRectModel {
  left: number;
  top: number;
  width: number;
  height: number;
}

export interface ScreenGeometryModel {
  widthPx: number;
  heightPx: number;
  densityPixels: number;
  ppi: number;
  defaultCornerRadiusPx: number;
  cutoutRects: CutoutRectModel[];
}

export class ScreenGeometryProvider {
  static async load(): Promise<ScreenGeometryModel> {
    const d: display.Display = display.getDefaultDisplaySync();
    const widthPx = d.width;
    const heightPx = d.height;
    const densityPixels = d.densityPixels > 0 ? d.densityPixels : 3.0;
    const rawPpi = (d.xDPI + d.yDPI) / 2;
    const ppi = rawPpi >= 120 && rawPpi <= 800 ? rawPpi : Math.max(d.densityDPI, 160);

    const cutoutRects: CutoutRectModel[] = [];
    try {
      const cutoutInfo: display.CutoutInfo = await d.getCutoutInfo();
      if (cutoutInfo && cutoutInfo.boundingRects) {
        for (const r of cutoutInfo.boundingRects) {
          cutoutRects.push({
            left: r.left,
            top: r.top,
            width: r.width,
            height: r.height
          });
        }
      }
    } catch (_err) {
      // 无挖孔或系统不支持时保持空列表
    }

    return {
      widthPx,
      heightPx,
      densityPixels,
      ppi,
      defaultCornerRadiusPx: Math.round(32 * densityPixels),
      cutoutRects
    };
  }

  static millimeters(px: number, ppi: number): number {
    return ppi > 0 ? (px / ppi) * 25.4 : 0;
  }
}
