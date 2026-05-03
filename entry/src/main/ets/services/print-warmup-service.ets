import { print } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { DOMAIN, TAG } from '../constants/editor-constants';

export class PrintWarmupController {
  private timer: number = -1;
  private started: boolean = false;

  schedule(): void {
    if (this.started) {
      return;
    }
    if (this.timer >= 0) {
      clearTimeout(this.timer);
      this.timer = -1;
    }
    this.timer = setTimeout((): void => {
      this.timer = -1;
      this.started = true;
      void this.warmUp();
    }, 800) as number;
  }

  private async warmUp(): Promise<void> {
    try {
      // Prime the HarmonyOS print service after cold start so first PDF export does not block the UI.
      await print.getAddedPrinters();
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'Print warmup failed: %{public}s', JSON.stringify(err));
    }
  }
}
