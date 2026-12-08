import { window } from '@kit.ArkUI';
import { ScreenGeometryModel, ScreenGeometryProvider } from '../core/ScreenGeometry';
import { LevelReading, OhosSensorsManager } from '../core/SensorsManager';
import { OutlineCanvas } from '../components/OutlineCanvas';
import { OcclusionRuler } from '../components/OcclusionRuler';
import { LevelOverlay } from '../components/LevelOverlay';

type AppMode = 'home' | 'applying' | 'inspect';
type InspectTab = 'ruler' | 'white' | 'screenTest';

interface ColorOption {
  label: string;
  hex: string;
}

const SCREEN_TEST_COLORS: ColorOption[] = [
  { label: '纯黑查灰', hex: '#000000' },
  { label: '红', hex: '#FF0000' },
  { label: '绿', hex: '#00FF00' },
  { label: '蓝', hex: '#0000FF' },
  { label: '灰阶', hex: '#808080' }
];

const COLOR_OPTIONS: ColorOption[] = [
  { label: '纯白', hex: '#FFFFFF' },
  { label: '荧光绿', hex: '#22FF88' },
  { label: '红', hex: '#FF3D3D' }
];

@Entry
@Component
struct Index {
  @State mode: AppMode = 'home';
  @State inspectTab: InspectTab = 'ruler';
  @State screenTestHex: string = '#000000';
  @State showInspectControls: boolean = true;

  @State lineColorHex: string = '#FFFFFF';
  @State lineWidthPx: number = 2;
  @State showLevel: boolean = false;
  @State showCenterAxis: boolean = false;
  @State autoBrightness: boolean = true;
  @State insetOffsetPx: number = 0;
  @State cornerRadiusPx: number = 96;
  @State showAdvancedPanel: boolean = false;

  @State showOutlineInApplying: boolean = true;
  @State showEntryToast: boolean = false;
  @State exitProgress: number = 0;

  @State rollDeg: number = 0;
  @State pitchDeg: number = 0;
  @State isLevel: boolean = false;

  @State geometry: ScreenGeometryModel = {
    widthPx: 1260,
    heightPx: 2720,
    densityPixels: 3.0,
    ppi: 460,
    defaultCornerRadiusPx: 96,
    cutoutRects: []
  };

  private sensors = new OhosSensorsManager();
  private touchOrigins: Map<number, [number, number]> = new Map();
  private holdTimerId: number = -1;
  private holdStartMs: number = 0;
  private invalidatedUntilRelease: boolean = false;
  private toastTimerId: number = -1;

  aboutToAppear(): void {
    ScreenGeometryProvider.load().then((geo: ScreenGeometryModel) => {
      this.geometry = geo;
      this.cornerRadiusPx = geo.defaultCornerRadiusPx;
    });
  }

  aboutToDisappear(): void {
    this.sensors.stop();
    this.clearHoldTimer();
    this.restoreWindowState();
  }

  onBackPress(): boolean {
    if (this.mode === 'applying') {
      // 贴膜锁屏态屏蔽系统返回防误触
      return true;
    }
    if (this.mode === 'inspect') {
      this.exitToHome();
      return true;
    }
    return false;
  }

  private enterApplying(): void {
    this.mode = 'applying';
    this.showOutlineInApplying = true;
    this.showEntryToast = true;
    this.applyWindowState(true, this.autoBrightness ? 0.92 : -1);

    if (this.toastTimerId !== -1) {
      clearTimeout(this.toastTimerId);
    }
    this.toastTimerId = setTimeout(() => {
      this.showEntryToast = false;
    }, 2200);

    this.sensors.start(
      this.showLevel,
      true,
      (reading: LevelReading) => {
        this.rollDeg = reading.rollDeg;
        this.pitchDeg = reading.pitchDeg;
        this.isLevel = reading.isLevel;
      },
      () => {
        this.showOutlineInApplying = !this.showOutlineInApplying;
      }
    );
  }

  private enterInspect(): void {
    this.mode = 'inspect';
    this.inspectTab = 'ruler';
    this.showInspectControls = true;
    this.applyWindowState(true, this.autoBrightness ? 0.92 : -1);
  }

  private exitToHome(): void {
    this.sensors.stop();
    this.clearHoldTimer();
    this.mode = 'home';
    this.restoreWindowState();
  }

  private applyWindowState(hideBars: boolean, brightness: number): void {
    const win = AppStorage.get<window.Window>('mainWindow');
    if (!win) {
      return;
    }
    win.setWindowSystemBarEnable(hideBars ? [] : ['status', 'navigation']).catch(() => {});
    win.setWindowKeepScreenOn(hideBars).catch(() => {});
    win.setWindowBrightness(brightness).catch(() => {});
  }

  private restoreWindowState(): void {
    this.applyWindowState(false, -1);
  }

  private handleApplyingTouch(event: TouchEvent): void {
    for (const t of event.changedTouches) {
      if (t.type === TouchType.Down) {
        this.touchOrigins.set(t.id, [t.x, t.y]);
      } else if (t.type === TouchType.Move) {
        const origin = this.touchOrigins.get(t.id);
        if (origin) {
          const dist = Math.hypot(t.x - origin[0], t.y - origin[1]);
          if (dist > 12) {
            this.invalidatedUntilRelease = true;
            this.clearHoldTimer();
          }
        }
      } else if (t.type === TouchType.Up || t.type === TouchType.Cancel) {
        this.touchOrigins.delete(t.id);
      }
    }

    if (this.touchOrigins.size === 0) {
      this.invalidatedUntilRelease = false;
    }

    if (this.touchOrigins.size === 2 && !this.invalidatedUntilRelease) {
      if (this.holdTimerId === -1) {
        this.holdStartMs = Date.now();
        this.holdTimerId = setInterval(() => {
          const elapsed = Date.now() - this.holdStartMs;
          const frac = Math.min(1, Math.max(0, elapsed / 1000));
          this.exitProgress = frac;
          if (frac >= 1) {
            this.invalidatedUntilRelease = true;
            this.exitToHome();
          }
        }, 16);
      }
    } else {
      this.clearHoldTimer();
    }
  }

  private clearHoldTimer(): void {
    if (this.holdTimerId !== -1) {
      clearInterval(this.holdTimerId);
      this.holdTimerId = -1;
    }
    this.exitProgress = 0;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.mode === 'home') {
        OutlineCanvas({
          geometry: this.geometry,
          lineColorHex: this.lineColorHex,
          lineWidthPx: this.lineWidthPx,
          insetOffsetPx: this.insetOffsetPx,
          cornerRadiusPx: this.cornerRadiusPx,
          showOutline: true,
          showCenterAxis: this.showCenterAxis
        })

        // 首页中央极简控制卡
        Column({ space: 18 }) {
          Column({ space: 4 }) {
            Text('强迫症贴膜')
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Text('AA 区物理像素对位 · 屏内防误触')
              .fontSize(12)
              .fontColor('#94FFFFFF')
          }

          // 线色
          Row() {
            Text('线条颜色').fontSize(14).fontColor('#E0FFFFFF')
            Blank()
            Row({ space: 8 }) {
              ForEach(COLOR_OPTIONS, (opt: ColorOption) => {
                Text(opt.label)
                  .fontSize(12)
                  .fontColor(this.lineColorHex === opt.hex ? '#000000' : '#D0FFFFFF')
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .backgroundColor(this.lineColorHex === opt.hex ? '#FFFFFF' : '#1AFFFFFF')
                  .borderRadius(14)
                  .onClick(() => {
                    this.lineColorHex = opt.hex;
                  })
              })
            }
          }.width('100%')

          // 线宽
          Row() {
            Text('线条粗细').fontSize(14).fontColor('#E0FFFFFF')
            Blank()
            Row({ space: 8 }) {
              ForEach([1, 2, 3], (px: number) => {
                Text(`${px}px`)
                  .fontSize(12)
                  .fontColor(this.lineWidthPx === px ? '#000000' : '#D0FFFFFF')
                  .width(46)
                  .height(28)
                  .textAlign(TextAlign.Center)
                  .backgroundColor(this.lineWidthPx === px ? '#FFFFFF' : '#1AFFFFFF')
                  .borderRadius(14)
                  .onClick(() => {
                    this.lineWidthPx = px;
                  })
              })
            }
          }.width('100%')

          // 水平仪开关
          Row() {
            Column({ space: 2 }) {
              Text('十字水平仪').fontSize(14).fontColor('#E0FFFFFF')
              Text('辅助手机放平，贴 UV 膜更稳').fontSize(11).fontColor('#73FFFFFF')
            }.alignItems(HorizontalAlign.Start)
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.showLevel })
              .selectedColor('#22FF88')
              .onChange((isOn: boolean) => {
                this.showLevel = isOn;
              })
          }.width('100%')

          // 主按钮
          Button('进入贴膜模式')
            .width('100%')
            .height(48)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#000000')
            .backgroundColor('#22FF88')
            .borderRadius(14)
            .onClick(() => this.enterApplying())

          Text('轻敲桌面两下 显隐线条（纯黑查灰） · 双指长按 1 秒退出')
            .fontSize(11)
            .fontColor('#80FFFFFF')
            .textAlign(TextAlign.Center)

          Divider().color('#1FFFFFFF')

          Row() {
            Text('贴后验收')
              .fontSize(13)
              .fontColor('#E0FFFFFF')
              .onClick(() => this.enterInspect())
            Blank()
            Text(this.showAdvancedPanel ? '收起微调' : '屏幕微调')
              .fontSize(13)
              .fontColor('#B3FFFFFF')
              .onClick(() => {
                this.showAdvancedPanel = !this.showAdvancedPanel;
              })
          }.width('100%')

          if (this.showAdvancedPanel) {
            Column({ space: 10 }) {
              Row() {
                Text('中心对齐十字虚线（无黑边膜）').fontSize(12).fontColor('#CCFFFFFF')
                Blank()
                Toggle({ type: ToggleType.Switch, isOn: this.showCenterAxis })
                  .selectedColor('#22FF88')
                  .onChange((isOn: boolean) => {
                    this.showCenterAxis = isOn;
                  })
              }.width('100%')

              Row() {
                Text(`轮廓微内缩：${this.insetOffsetPx} px`).fontSize(12).fontColor('#CCFFFFFF')
                Blank()
                Slider({ value: this.insetOffsetPx, min: 0, max: 6, step: 1 })
                  .width(140)
                  .selectedColor('#22FF88')
                  .onChange((val: number) => {
                    this.insetOffsetPx = Math.round(val);
                  })
              }.width('100%')

              Row() {
                Text(`圆角微调：${Math.round(this.cornerRadiusPx)} px`).fontSize(12).fontColor('#CCFFFFFF')
                Blank()
                Slider({ value: this.cornerRadiusPx, min: 0, max: 200, step: 2 })
                  .width(140)
                  .selectedColor('#22FF88')
                  .onChange((val: number) => {
                    this.cornerRadiusPx = val;
                  })
              }.width('100%')
            }
          }
        }
        .padding(22)
        .margin({ left: 26, right: 26 })
        .backgroundColor('#E014161B')
        .borderRadius(24)
        .border({ width: 0.8, color: '#24FFFFFF' })
      } else if (this.mode === 'applying') {
        OutlineCanvas({
          geometry: this.geometry,
          lineColorHex: this.lineColorHex,
          lineWidthPx: this.lineWidthPx,
          insetOffsetPx: this.insetOffsetPx,
          cornerRadiusPx: this.cornerRadiusPx,
          showOutline: this.showOutlineInApplying,
          showCenterAxis: this.showCenterAxis
        })

        if (this.showOutlineInApplying && this.showLevel) {
          LevelOverlay({
            rollDeg: this.rollDeg,
            pitchDeg: this.pitchDeg,
            isLevel: this.isLevel
          })
        }

        if (this.showEntryToast) {
          Column({ space: 4 }) {
            Text('轻敲桌面两下 显隐线条（纯黑查灰）')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor('#EBFFFFFF')
            Text('双指静止长按屏幕 1 秒退出')
              .fontSize(12)
              .fontColor('#9EFFFFFF')
          }
          .padding({ left: 18, right: 18, top: 12, bottom: 12 })
          .backgroundColor('#C8000000')
          .borderRadius(16)
          .hitTestBehavior(HitTestMode.None)
        }

        if (this.exitProgress > 0.04) {
          Column({ space: 8 }) {
            Progress({ value: this.exitProgress * 100, total: 100, type: ProgressType.Ring })
              .width(58)
              .color('#22FF88')
            Text('继续按住退出贴膜模式')
              .fontSize(12)
              .fontColor('#DCFFFFFF')
          }
          .padding(18)
          .backgroundColor('#C8000000')
          .borderRadius(18)
          .hitTestBehavior(HitTestMode.None)
        }

        // 全屏防误触捕获层
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(Color.Transparent)
          .onTouch((e: TouchEvent) => this.handleApplyingTouch(e))
      } else {
        // 贴后验收页
        Stack({ alignContent: Alignment.Bottom }) {
          if (this.inspectTab === 'ruler') {
            OcclusionRuler({
              geometry: this.geometry,
              cornerRadiusPx: this.cornerRadiusPx
            })
          } else if (this.inspectTab === 'white') {
            Column().width('100%').height('100%').backgroundColor('#FFFFFF')
          } else {
            Column().width('100%').height('100%').backgroundColor(this.screenTestHex)
          }

          if (this.showInspectControls) {
            Column({ space: 10 }) {
              if (this.inspectTab === 'screenTest') {
                Row({ space: 6 }) {
                  ForEach(SCREEN_TEST_COLORS, (c: ColorOption) => {
                    Text(c.label)
                      .fontSize(11)
                      .fontColor(this.screenTestHex === c.hex ? '#000000' : '#E0FFFFFF')
                      .padding({ left: 9, right: 9, top: 6, bottom: 6 })
                      .backgroundColor(this.screenTestHex === c.hex ? '#FFFFFF' : '#B8000000')
                      .borderRadius(14)
                      .onClick(() => {
                        this.screenTestHex = c.hex;
                        this.applyWindowState(true, c.hex === '#000000' ? -1 : 0.95);
                      })
                  })
                }
                .padding(5)
                .backgroundColor('#B0000000')
                .borderRadius(20)
              }

              Row({ space: 6 }) {
                Text('挡屏标尺')
                  .fontSize(12)
                  .fontColor(this.inspectTab === 'ruler' ? '#000000' : '#E0FFFFFF')
                  .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                  .backgroundColor(this.inspectTab === 'ruler' ? '#FFFFFF' : Color.Transparent)
                  .borderRadius(16)
                  .onClick(() => {
                    this.inspectTab = 'ruler';
                    this.applyWindowState(true, this.autoBrightness ? 0.92 : -1);
                  })

                Text('照气泡')
                  .fontSize(12)
                  .fontColor(this.inspectTab === 'white' ? '#000000' : '#E0FFFFFF')
                  .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                  .backgroundColor(this.inspectTab === 'white' ? '#FFFFFF' : Color.Transparent)
                  .borderRadius(16)
                  .onClick(() => {
                    this.inspectTab = 'white';
                    this.applyWindowState(true, 1.0);
                  })

                Text('查灰验屏')
                  .fontSize(12)
                  .fontColor(this.inspectTab === 'screenTest' ? '#000000' : '#E0FFFFFF')
                  .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                  .backgroundColor(this.inspectTab === 'screenTest' ? '#FFFFFF' : Color.Transparent)
                  .borderRadius(16)
                  .onClick(() => {
                    this.inspectTab = 'screenTest';
                    this.applyWindowState(true, this.screenTestHex === '#000000' ? -1 : 0.95);
                  })

                Text('✕')
                  .fontSize(14)
                  .fontColor('#FFFFFF')
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .onClick(() => this.exitToHome())
              }
              .padding(6)
              .backgroundColor('#CC000000')
              .borderRadius(24)
            }
            .margin({ bottom: 32 })
          }
        }
        .width('100%')
        .height('100%')
        .onClick(() => {
          this.showInspectControls = !this.showInspectControls;
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
  }
}
