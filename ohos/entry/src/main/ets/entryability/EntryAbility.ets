import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

export default class EntryAbility extends UIAbility {
  private mainWindow: window.Window | null = null;

  onCreate(_want: Want, _launchParam: AbilityConstant.LaunchParam): void {
    // 入口初始化
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.getMainWindow((err, win) => {
      if (!err && win) {
        this.mainWindow = win;
        AppStorage.setOrCreate<window.Window>('mainWindow', win);
        win.setWindowLayoutFullScreen(true).catch(() => {});
        win.setWindowBackgroundColor('#000000');
      }
    });

    windowStage.loadContent('pages/Index', () => {});
  }

  onBackground(): void {
    // 退到后台立即还原亮度与常亮，防止残留高亮
    if (this.mainWindow) {
      this.mainWindow.setWindowBrightness(-1).catch(() => {});
      this.mainWindow.setWindowKeepScreenOn(false).catch(() => {});
    }
  }
}
