import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { AppState } from '../models/HabitModels';
import { createInitialAppState, ensureTodayState, recalculate } from './GameRules';

const STORE_NAME = 'habit_rpg_store';
const STATE_KEY = 'app_state';
const STATE_FILE = 'habit_rpg_state.json';

export class LocalStore {
  static async load(context: common.UIAbilityContext): Promise<AppState> {
    const fileState: AppState | undefined = await LocalStore.loadFromFile(context);
    if (fileState) {
      return ensureTodayState(fileState);
    }

    try {
      const pref = await preferences.getPreferences(context, { name: STORE_NAME });
      const raw = await pref.get(STATE_KEY, '');
      if (typeof raw === 'string' && raw.length > 0) {
        return ensureTodayState(JSON.parse(raw) as AppState);
      }
    } catch (error) {
      console.error(`load local state failed: ${JSON.stringify(error)}`);
    }
    return recalculate(createInitialAppState());
  }

  static async save(context: common.UIAbilityContext, state: AppState): Promise<boolean> {
    const fileSaved = LocalStore.saveToFile(context, state);
    if (fileSaved) {
      LocalStore.saveToPreferences(context, state);
      return true;
    }

    return await LocalStore.saveToPreferences(context, state);
  }

  private static statePath(context: common.UIAbilityContext): string {
    return `${context.filesDir}/${STATE_FILE}`;
  }

  private static async loadFromFile(context: common.UIAbilityContext): Promise<AppState | undefined> {
    try {
      const raw: string = await fileIo.readText(LocalStore.statePath(context));
      if (raw.length > 0) {
        return JSON.parse(raw) as AppState;
      }
    } catch (error) {
      console.error(`load file state failed: ${JSON.stringify(error)}`);
    }
    return undefined;
  }

  private static saveToFile(context: common.UIAbilityContext, state: AppState): boolean {
    const path = LocalStore.statePath(context);
    const raw = JSON.stringify(recalculate(state));
    let file: fileIo.File | undefined = undefined;
    try {
      file = fileIo.openSync(path, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      fileIo.writeSync(file.fd, raw);
      fileIo.fsyncSync(file.fd);
      fileIo.closeSync(file);
      file = undefined;

      const verifyRaw = fileIo.readTextSync(path);
      const verified = JSON.parse(verifyRaw) as AppState;
      return verified.currentDate === state.currentDate && verifyRaw.length === raw.length;
    } catch (error) {
      console.error(`save file state failed: ${JSON.stringify(error)}`);
      if (file) {
        try {
          fileIo.closeSync(file);
        } catch (closeError) {
          console.error(`close file failed: ${JSON.stringify(closeError)}`);
        }
      }
      return false;
    }
  }

  private static async saveToPreferences(context: common.UIAbilityContext, state: AppState): Promise<boolean> {
    try {
      const pref = await preferences.getPreferences(context, { name: STORE_NAME });
      await pref.put(STATE_KEY, JSON.stringify(recalculate(state)));
      await pref.flush();
      return true;
    } catch (error) {
      console.error(`save preference state failed: ${JSON.stringify(error)}`);
      return false;
    }
  }
}
