import { common } from '@kit.AbilityKit';
import { vibrator } from '@kit.SensorServiceKit';
import {
  AppState,
  CoinTransaction,
  CompletionState,
  DailyLog,
  Habit,
  HabitSkill,
  HabitType,
  SkillNode,
  WeeklyTask
} from '../models/HabitModels';
import {
  createInitialAppState,
  ensureTodayState,
  logTotalCoins,
  logTotalXp,
  nextLevelRemainingXp,
  recalculate,
  redeemEntertainmentBudget,
  updateLog
} from '../services/GameRules';
import { LocalStore } from '../services/LocalStore';

@Entry
@Component
struct Index {
  @State private appState: AppState = recalculate(createInitialAppState());
  @State private selectedTab: string = 'today';
  @State private redeemYuan: string = '';
  @State private syncText: string = '读取中';
  @State private isLoading: boolean = true;
  @State private saveEffectVisible: boolean = false;
  private saveChain: Promise<void> = Promise.resolve();

  aboutToAppear(): void {
    this.loadState();
  }

  async loadState(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    try {
      this.appState = ensureTodayState(await LocalStore.load(context));
      this.syncText = '已读取本地数据';
    } finally {
      this.isLoading = false;
    }
  }

  async persist(state: AppState, withFeedback: boolean = false): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    this.appState = state;
    this.syncText = '保存中';
    const snapshot = recalculate(state);
    this.saveChain = this.saveChain.then(async (): Promise<void> => {
      const saved = await LocalStore.save(context, snapshot);
      this.syncText = saved ? `已保存并校验 ${this.shortTime()}` : '保存失败';
      if (saved && withFeedback) {
        this.triggerSaveFeedback();
      }
    });
    await this.saveChain;
  }

  private patchLog(habitId: string, field: string, value: number | string): void {
    this.appState = updateLog(this.appState, habitId, field, value);
    this.syncText = '未保存';
  }

  private patchStudyTime(field: string, value: string): void {
    const log = this.logFor('study');
    let hours = Math.floor(log.amount / 60);
    let minutes = log.amount % 60;
    if (field === 'hours') {
      hours = Math.max(0, Math.floor(Number(value)));
      if (Number.isNaN(hours)) {
        hours = 0;
      }
    } else {
      minutes = Math.max(0, Math.floor(Number(value)));
      if (Number.isNaN(minutes)) {
        minutes = 0;
      }
      minutes = Math.min(minutes, 59);
    }
    this.patchLog('study', 'amount', hours * 60 + minutes);
  }

  private redeem(): void {
    const yuan = Number(this.redeemYuan);
    const next = redeemEntertainmentBudget(this.appState, yuan);
    this.redeemYuan = '';
    this.persist(next);
  }

  private saveToday(): void {
    this.persist(this.appState, true);
  }

  private triggerSaveFeedback(): void {
    this.saveEffectVisible = true;
    vibrator.startVibration({ type: 'time', duration: 35 }, { usage: 'touch' })
      .catch((): void => {
      });
    setTimeout((): void => {
      this.saveEffectVisible = false;
    }, 900);
  }

  private logFor(habitId: string): DailyLog {
    return this.appState.logs.find((log: DailyLog): boolean => {
      return log.habitId === habitId && log.date === this.appState.currentDate;
    }) as DailyLog;
  }

  private skillFor(habitId: string): HabitSkill {
    return this.appState.skills.find((skill: HabitSkill): boolean => skill.habitId === habitId) as HabitSkill;
  }

  private shortTime(): string {
    const date = new Date();
    const hour = `${date.getHours()}`.padStart(2, '0');
    const minute = `${date.getMinutes()}`.padStart(2, '0');
    return `${hour}:${minute}`;
  }

  private activeHabitCount(): number {
    return this.appState.habits.filter((habit: Habit): boolean => habit.active && this.habitHasDailyGoal(habit)).length;
  }

  private completedHabitCount(): number {
    return this.appState.habits.filter((habit: Habit): boolean => {
      return habit.active && this.habitHasDailyGoal(habit) && this.logFor(habit.id).reward.targetMet;
    }).length;
  }

  private todayXp(): number {
    return this.appState.habits
      .filter((habit: Habit): boolean => habit.active)
      .reduce((sum: number, habit: Habit): number => sum + logTotalXp(this.logFor(habit.id)), 0);
  }

  private todayCoins(): number {
    return this.appState.habits
      .filter((habit: Habit): boolean => habit.active)
      .reduce((sum: number, habit: Habit): number => sum + logTotalCoins(this.logFor(habit.id)), 0);
  }

  private habitProgress(habit: Habit): number {
    const log = this.logFor(habit.id);
    if (habit.id === 'study') {
      return Math.floor(Math.min(this.weeklyProgressFor('study') / 1680, 1) * 100);
    }
    if (habit.type === HabitType.Vocab) {
      const newPart = habit.targetNewCount > 0 ? Math.min(log.newCount / habit.targetNewCount, 1) : 1;
      const reviewPart = habit.targetReviewCount > 0 ? Math.min(log.reviewCount / habit.targetReviewCount, 1) : 1;
      return Math.floor((newPart + reviewPart) * 50);
    }
    if (habit.type === HabitType.Completion) {
      return log.reward.targetMet ? 100 : 0;
    }
    if (habit.targetValue <= 0) {
      return 0;
    }
    return Math.floor(Math.min(log.amount / habit.targetValue, 1) * 100);
  }

  private habitProgressText(habit: Habit): string {
    const log = this.logFor(habit.id);
    if (habit.id === 'study') {
      return `今日 ${this.formatMinutes(log.amount)} · 本周 ${this.formatMinutes(this.weeklyProgressFor('study'))}/28小时`;
    }
    if (habit.type === HabitType.Vocab) {
      return `${log.newCount}/${habit.targetNewCount} 新词 · ${log.reviewCount}/${habit.targetReviewCount} 复习`;
    }
    if (habit.type === HabitType.Completion) {
      if (log.completion === CompletionState.Done) {
        return '今日已完成';
      }
      if (log.completion === CompletionState.Rest) {
        return '休息日已记录';
      }
      return '等待记录';
    }
    return `${log.amount}/${habit.targetValue} ${habit.unit}`;
  }

  private habitHasDailyGoal(habit: Habit): boolean {
    return habit.id !== 'study';
  }

  private formatMinutes(minutes: number): string {
    const clean = Math.max(0, Math.floor(minutes));
    const hours = Math.floor(clean / 60);
    const rest = clean % 60;
    if (hours > 0 && rest > 0) {
      return `${hours}小时${rest}分`;
    }
    if (hours > 0) {
      return `${hours}小时`;
    }
    return `${rest}分`;
  }

  private formatReward(value: number): string {
    const rounded = Math.round(value * 10) / 10;
    if (Math.floor(rounded) === rounded) {
      return `${rounded}`;
    }
    return rounded.toFixed(1);
  }

  private weeklyProgressFor(habitId: string): number {
    return this.appState.logs
      .filter((log: DailyLog): boolean => this.isCurrentWeek(log.date) && log.habitId === habitId)
      .reduce((sum: number, log: DailyLog): number => sum + log.amount, 0);
  }

  private weeklyDoneCountFor(habitId: string): number {
    return this.appState.logs
      .filter((log: DailyLog): boolean => {
        return this.isCurrentWeek(log.date) && log.habitId === habitId && log.completion === CompletionState.Done;
      }).length;
  }

  private isCurrentWeek(dateKey: string): boolean {
    const target = new Date(`${dateKey}T00:00:00`);
    const now = new Date();
    const start = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const offset = (start.getDay() + 6) % 7;
    start.setDate(start.getDate() - offset);
    const end = new Date(start);
    end.setDate(start.getDate() + 7);
    return target.getTime() >= start.getTime() && target.getTime() < end.getTime();
  }

  private periodStart(period: string): Date {
    const now = new Date();
    const start = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    if (period === 'week') {
      const offset = (start.getDay() + 6) % 7;
      start.setDate(start.getDate() - offset);
      return start;
    }
    if (period === 'month') {
      return new Date(now.getFullYear(), now.getMonth(), 1);
    }
    return new Date(now.getFullYear(), 0, 1);
  }

  private periodLabel(period: string): string {
    if (period === 'week') {
      return '本周';
    }
    if (period === 'month') {
      return '本月';
    }
    return '今年';
  }

  private isInPeriod(dateKey: string, period: string): boolean {
    const target = new Date(`${dateKey}T00:00:00`);
    const start = this.periodStart(period);
    const now = new Date();
    const end = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1);
    return target.getTime() >= start.getTime() && target.getTime() < end.getTime();
  }

  private periodLogs(period: string): DailyLog[] {
    return this.appState.logs.filter((log: DailyLog): boolean => this.isInPeriod(log.date, period));
  }

  private periodRecordDays(period: string): number {
    return this.logDateKeys().filter((date: string): boolean => this.isInPeriod(date, period) && this.dayHasRecord(date)).length;
  }

  private periodAllClearDays(period: string): number {
    const targetCount = this.activeHabitCount();
    return this.logDateKeys().filter((date: string): boolean => {
      return this.isInPeriod(date, period) && targetCount > 0 && this.dayTargetMetCount(date) >= targetCount;
    }).length;
  }

  private periodTargetMetCount(period: string): number {
    return this.periodLogs(period).filter((log: DailyLog): boolean => log.reward.targetMet).length;
  }

  private periodXp(period: string): number {
    return this.periodLogs(period).reduce((sum: number, log: DailyLog): number => sum + logTotalXp(log), 0);
  }

  private periodCoins(period: string): number {
    return this.periodLogs(period).reduce((sum: number, log: DailyLog): number => sum + logTotalCoins(log), 0);
  }

  private periodMinutes(period: string): number {
    return this.periodLogs(period)
      .filter((log: DailyLog): boolean => {
        const habit = this.appState.habits.find((item: Habit): boolean => item.id === log.habitId);
        return !!habit && habit.type === HabitType.Duration;
      })
      .reduce((sum: number, log: DailyLog): number => sum + log.amount, 0);
  }

  private periodWords(period: string): number {
    return this.periodLogs(period)
      .reduce((sum: number, log: DailyLog): number => sum + log.newCount + log.reviewCount, 0);
  }

  private periodDoneTimes(period: string): number {
    return this.periodLogs(period).filter((log: DailyLog): boolean => log.completion === CompletionState.Done).length;
  }

  private periodHeadline(period: string): string {
    const allClear = this.periodAllClearDays(period);
    const days = this.periodRecordDays(period);
    const minutes = this.periodMinutes(period);
    if (allClear >= 3 && period === 'week') {
      return '这一周节奏很硬';
    }
    if (allClear >= 8 && period === 'month') {
      return '这个月已经形成惯性';
    }
    if (days >= 100 && period === 'year') {
      return '今年的长期主义正在显形';
    }
    if (minutes >= 1680) {
      return '投入时长很扎实';
    }
    if (days > 0) {
      return '已经留下可见轨迹';
    }
    return '等待第一条记录';
  }

  private strongestHabit(period: string): string {
    let bestHabit = '';
    let bestScore = 0;
    this.appState.habits.forEach((habit: Habit): void => {
      const score = this.periodLogs(period)
        .filter((log: DailyLog): boolean => log.habitId === habit.id)
        .reduce((sum: number, log: DailyLog): number => sum + logTotalXp(log), 0);
      if (score > bestScore) {
        bestScore = score;
        bestHabit = habit.name;
      }
    });
    return bestHabit.length > 0 ? bestHabit : '暂无';
  }

  private logDateKeys(): string[] {
    const dates: string[] = [];
    this.appState.logs.forEach((log: DailyLog): void => {
      if (!dates.includes(log.date)) {
        dates.push(log.date);
      }
    });
    return dates;
  }

  private dateKeyOffset(daysAgo: number): string {
    const date = new Date();
    date.setDate(date.getDate() - daysAgo);
    const year = date.getFullYear();
    const month = `${date.getMonth() + 1}`.padStart(2, '0');
    const day = `${date.getDate()}`.padStart(2, '0');
    return `${year}-${month}-${day}`;
  }

  private dayXp(date: string): number {
    return this.appState.logs
      .filter((log: DailyLog): boolean => log.date === date)
      .reduce((sum: number, log: DailyLog): number => sum + logTotalXp(log), 0);
  }

  private dayTargetMetCount(date: string): number {
    return this.appState.habits
      .filter((habit: Habit): boolean => habit.active && this.habitHasDailyGoal(habit))
      .filter((habit: Habit): boolean => {
        const log = this.appState.logs.find((item: DailyLog): boolean => item.habitId === habit.id && item.date === date);
        return !!log && log.reward.targetMet;
      }).length;
  }

  private heatColor(date: string): string {
    const count = this.dayTargetMetCount(date);
    const xp = this.dayXp(date);
    if (count === 0 && xp === 0) {
      return '#E7ECF2';
    }
    if (count <= 1) {
      return '#BFDDE4';
    }
    if (count <= 3) {
      return '#6FAFC1';
    }
    return '#176B87';
  }

  private daysAgo(dateKey: string): number {
    const target = new Date(`${dateKey}T00:00:00`);
    const now = new Date();
    const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    return Math.floor((today.getTime() - target.getTime()) / 86400000);
  }

  private isPastYear(dateKey: string): boolean {
    const ago = this.daysAgo(dateKey);
    return ago >= 0 && ago < 365;
  }

  private dayHasRecord(date: string): boolean {
    return this.appState.logs.some((log: DailyLog): boolean => {
      return log.date === date && (log.newCount > 0 || log.reviewCount > 0 ||
        log.amount > 0 || log.completion !== CompletionState.None);
    });
  }

  private habitLogForDate(habitId: string, date: string): DailyLog | undefined {
    return this.appState.logs.find((log: DailyLog): boolean => log.habitId === habitId && log.date === date);
  }

  private habitHasRecordOnDate(habitId: string, date: string): boolean {
    const log = this.habitLogForDate(habitId, date);
    return !!log && (log.newCount > 0 || log.reviewCount > 0 || log.amount > 0 ||
      log.completion !== CompletionState.None);
  }

  private yearlyRecordDays(): number {
    return this.logDateKeys().filter((date: string): boolean => {
      return this.isPastYear(date) && this.dayHasRecord(date);
    }).length;
  }

  private yearlyAllClearDays(): number {
    const targetCount = this.activeHabitCount();
    return this.logDateKeys().filter((date: string): boolean => {
      return this.isPastYear(date) && targetCount > 0 && this.dayTargetMetCount(date) >= targetCount;
    }).length;
  }

  private yearlyXp(): number {
    return this.logDateKeys()
      .filter((date: string): boolean => this.isPastYear(date))
      .reduce((sum: number, date: string): number => sum + this.dayXp(date), 0);
  }

  private yearlyStudyMinutes(): number {
    return this.appState.logs
      .filter((log: DailyLog): boolean => log.habitId === 'study' && this.isPastYear(log.date))
      .reduce((sum: number, log: DailyLog): number => sum + log.amount, 0);
  }

  private habitYearRecordDays(habitId: string): number {
    return this.logDateKeys().filter((date: string): boolean => {
      return this.isPastYear(date) && this.habitHasRecordOnDate(habitId, date);
    }).length;
  }

  private habitYearValue(habitId: string): string {
    const habit = this.appState.habits.find((item: Habit): boolean => item.id === habitId);
    if (!habit) {
      return '';
    }
    const logs = this.appState.logs.filter((log: DailyLog): boolean => {
      return log.habitId === habitId && this.isPastYear(log.date);
    });
    if (habit.type === HabitType.Vocab) {
      const words = logs.reduce((sum: number, log: DailyLog): number => sum + log.newCount + log.reviewCount, 0);
      return `${words} 词`;
    }
    if (habit.type === HabitType.Duration || habit.type === HabitType.Count) {
      const amount = logs.reduce((sum: number, log: DailyLog): number => sum + log.amount, 0);
      return habit.id === 'study' ? this.formatMinutes(amount) : `${amount} ${habit.unit}`;
    }
    const done = logs.filter((log: DailyLog): boolean => log.completion === CompletionState.Done).length;
    return `${done} 次`;
  }

  private habitYearTitle(habitId: string): string {
    const days = this.habitYearRecordDays(habitId);
    if (days >= 100) {
      return '长期坚持';
    }
    if (days >= 30) {
      return '进入轨道';
    }
    if (days >= 7) {
      return '稳定启动';
    }
    if (days >= 1) {
      return '已经开局';
    }
    return '等待记录';
  }

  private habitIntensity(habitId: string, date: string): number {
    const habit = this.appState.habits.find((item: Habit): boolean => item.id === habitId);
    const log = this.habitLogForDate(habitId, date);
    if (!habit || !log) {
      return 0;
    }
    if (habit.type === HabitType.Vocab) {
      const newPart = habit.targetNewCount > 0 ? Math.min(log.newCount / habit.targetNewCount, 1) : 1;
      const reviewPart = habit.targetReviewCount > 0 ? Math.min(log.reviewCount / habit.targetReviewCount, 1) : 1;
      const progress = (newPart + reviewPart) / 2;
      if (progress >= 1) {
        return 4;
      }
      if (progress >= 0.66) {
        return 3;
      }
      if (progress >= 0.33) {
        return 2;
      }
      return progress > 0 ? 1 : 0;
    }
    if (habit.type === HabitType.Duration || habit.type === HabitType.Count) {
      if (habit.id === 'study') {
        if (log.amount >= 180) {
          return 4;
        }
        if (log.amount >= 120) {
          return 3;
        }
        if (log.amount >= 60) {
          return 2;
        }
        return log.amount > 0 ? 1 : 0;
      }
      if (habit.targetValue <= 0) {
        return log.amount > 0 ? 1 : 0;
      }
      const progress = log.amount / habit.targetValue;
      if (progress >= 1.5) {
        return 4;
      }
      if (progress >= 1) {
        return 3;
      }
      if (progress >= 0.5) {
        return 2;
      }
      return progress > 0 ? 1 : 0;
    }
    if (log.completion === CompletionState.Done) {
      return 4;
    }
    if (log.completion === CompletionState.Rest) {
      return 2;
    }
    return 0;
  }

  private habitHeatColor(habitId: string, date: string): string {
    const level = this.habitIntensity(habitId, date);
    return this.habitHeatLevelColor(habitId, level);
  }

  private habitHeatLevelColor(habitId: string, level: number): string {
    if (level === 0) {
      return '#E7ECF2';
    }
    if (habitId === 'english') {
      return ['#D8F0F4', '#9FD3DE', '#4E9FB4', '#176B87'][level - 1];
    }
    if (habitId === 'japanese') {
      return ['#E5E7FF', '#B8BDF8', '#747DDF', '#4248A8'][level - 1];
    }
    if (habitId === 'guitar') {
      return ['#FDECCB', '#F6C96F', '#D99228', '#9A5B12'][level - 1];
    }
    if (habitId === 'reading') {
      return ['#DDF4E7', '#9BDBB8', '#42A46F', '#1F7048'][level - 1];
    }
    if (habitId === 'fitness') {
      return ['#FBE0DF', '#F2A5A1', '#D85C55', '#96342F'][level - 1];
    }
    if (habitId === 'study') {
      return ['#E2E8F0', '#B6C2D1', '#718096', '#344256'][level - 1];
    }
    return ['#FCE7D6', '#FDBA74', '#EA7A20', '#B45309'][level - 1];
  }

  private currentStreak(): number {
    let streak = 0;
    for (let day = 0; day < 365; day++) {
      const date = this.dateKeyOffset(day);
      if (this.dayHasRecord(date)) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  private allClearCount(): number {
    const targetCount = this.activeHabitCount();
    return this.logDateKeys().filter((date: string): boolean => {
      return targetCount > 0 && this.dayTargetMetCount(date) >= targetCount;
    }).length;
  }

  private bestDayXp(): number {
    let best = 0;
    this.logDateKeys().forEach((date: string): void => {
      best = Math.max(best, this.dayXp(date));
    });
    return best;
  }

  private heatmapWeekCount(): number {
    return 27;
  }

  private heatmapWeeks(): number[] {
    const weeks: number[] = [];
    for (let week = 0; week < this.heatmapWeekCount(); week++) {
      weeks.push(week);
    }
    return weeks;
  }

  private heatmapDays(): number[] {
    return [0, 1, 2, 3, 4, 5, 6];
  }

  private heatmapDate(week: number, day: number): string {
    return this.dateKeyOffset((this.heatmapWeekCount() - 1 - week) * 7 + (6 - day));
  }

  private monthName(monthIndex: number): string {
    return ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][monthIndex];
  }

  private heatmapMonthLabel(week: number): string {
    for (let day = 0; day < 7; day++) {
      const date = new Date(`${this.heatmapDate(week, day)}T00:00:00`);
      if (date.getDate() === 1) {
        return this.monthName(date.getMonth());
      }
    }
    return '';
  }

  private unlockedAchievementCount(): number {
    let count = 0;
    if (this.yearlyRecordDays() >= 1) {
      count++;
    }
    if (this.currentStreak() >= 3) {
      count++;
    }
    if (this.currentStreak() >= 7) {
      count++;
    }
    if (this.allClearCount() >= 1) {
      count++;
    }
    if (this.allClearCount() >= 3) {
      count++;
    }
    if (this.bestDayXp() >= 100) {
      count++;
    }
    if (this.weeklyProgressFor('study') >= 1680) {
      count++;
    }
    if (this.weeklyDoneCountFor('wall_stand') >= 5) {
      count++;
    }
    return count;
  }

  private totalAchievementCount(): number {
    return 8;
  }

  private weeklyTaskProgressText(task: WeeklyTask): string {
    if (task.completed) {
      return '完成';
    }
    if (task.habitId === 'study') {
      return `${this.formatMinutes(task.progress)}/${this.formatMinutes(task.target)}`;
    }
    return `${task.progress}/${task.target}`;
  }

  private saveButtonColor(): string {
    if (this.syncText === '未保存') {
      return '#176B87';
    }
    if (this.syncText === '保存失败') {
      return '#B91C1C';
    }
    return '#E4EEF3';
  }

  private saveButtonTextColor(): string {
    return this.syncText === '未保存' || this.syncText === '保存失败' ? '#FFFFFF' : '#176B87';
  }

  build() {
    Column() {
      this.Header()

      if (this.selectedTab === 'today') {
        this.TodayView()
      } else if (this.selectedTab === 'achievements') {
        this.AchievementView()
      } else if (this.selectedTab === 'skills') {
        this.SkillView()
      } else if (this.selectedTab === 'week') {
        this.WeekView()
      } else if (this.selectedTab === 'coins') {
        this.CoinView()
      } else {
        this.SettingsView()
      }

      this.TabBar()
    }
    .enabled(!this.isLoading)
    .width('100%')
    .height('100%')
    .backgroundColor('#EEF3F7')
  }

  @Builder
  Header() {
    Column() {
      Row() {
        Column() {
          Text(this.appState.profile.name)
            .fontSize(21)
            .fontWeight(FontWeight.Bold)
            .fontColor('#0F172A')
          Text(`Lv.${this.appState.profile.level} ${this.appState.profile.title}`)
            .fontSize(12)
            .fontColor('#176B87')
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row() {
          Text(this.formatReward(this.appState.profile.coinBalance))
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#936A00')
          Text('金币')
            .fontSize(12)
            .fontColor('#667085')
            .margin({ left: 4 })
        }
        .padding({ left: 12, right: 12, top: 7, bottom: 7 })
        .backgroundColor('#FFF5D6')
        .borderColor('#F4D47C')
        .borderWidth(1)
        .borderRadius(8)
      }
      .width('100%')

      Progress({
        value: this.appState.profile.totalXp % 500,
        total: 500,
        type: ProgressType.Linear
      })
        .width('100%')
        .height(6)
        .color('#176B87')
        .backgroundColor('#E4EEF3')
        .margin({ top: 12 })

      Row() {
        Text(`总 EXP ${this.formatReward(this.appState.profile.totalXp)}`)
          .fontSize(12)
          .fontColor('#667085')
        Blank()
        Text(`距下级 ${this.formatReward(nextLevelRemainingXp(this.appState.profile.totalXp))} EXP`)
          .fontSize(12)
          .fontColor('#667085')
      }
      .width('100%')
      .margin({ top: 6 })
    }
    .padding({ left: 18, right: 18, top: 14, bottom: 12 })
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderColor('#E1E7EF')
    .borderWidth({ bottom: 1 })
  }

  @Builder
  TodayView() {
    Scroll() {
      Column() {
        Row() {
          Column() {
            Text('今日任务')
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor('#0F172A')
            Text(`${this.appState.currentDate} · ${this.syncText}`)
              .fontSize(12)
              .fontColor(this.syncText === '保存失败' ? '#B91C1C' : '#667085')
              .margin({ top: 3 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Button('保存今日')
            .height(40)
            .fontSize(14)
            .backgroundColor(this.saveButtonColor())
            .fontColor(this.saveButtonTextColor())
            .onClick(() => {
              this.saveToday()
            })
        }
        .width('100%')
        .margin({ bottom: 10 })

        if (this.saveEffectVisible) {
          Row() {
            Text('已保存')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor('#067647')
            Text('今日数据已写入本地')
              .fontSize(12)
              .fontColor('#475467')
              .margin({ left: 8 })
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 9, bottom: 9 })
          .backgroundColor('#EAF8F0')
          .borderColor('#A7E3BF')
          .borderWidth(1)
          .borderRadius(8)
          .margin({ bottom: 10 })
        }

        Row() {
          this.TodayMetric('今日 EXP', this.formatReward(this.todayXp()))
          this.TodayMetric('今日金币', `+${this.formatReward(this.todayCoins())}`)
          this.TodayMetric('完成', `${this.completedHabitCount()}/${this.activeHabitCount()}`)
        }
        .width('100%')
        .margin({ bottom: 12 })

        ForEach(this.appState.habits.filter((habit: Habit): boolean => habit.active), (habit: Habit) => {
          this.HabitCard(habit)
        }, (habit: Habit): string => habit.id)
      }
      .padding({ left: 14, right: 14, top: 16, bottom: 92 })
    }
    .layoutWeight(1)
  }

  @Builder
  TodayMetric(label: string, value: string) {
    Column() {
      Text(value)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor('#0F172A')
      Text(label)
        .fontSize(11)
        .fontColor('#667085')
        .margin({ top: 2 })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .padding({ left: 10, top: 8, bottom: 8 })
    .margin({ right: 6 })
    .backgroundColor('#FFFFFF')
    .borderColor('#E1E7EF')
    .borderWidth(1)
    .borderRadius(8)
  }

  @Builder
  HabitCard(habit: Habit) {
    Column() {
      Row() {
        Column() {
          Text(habit.name)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#0F172A')
          Text(this.habitProgressText(habit))
            .fontSize(12)
            .fontColor('#667085')
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        this.RewardPill(this.logFor(habit.id))
      }
      .width('100%')

      Progress({
        value: this.habitProgress(habit),
        total: 100,
        type: ProgressType.Linear
      })
        .width('100%')
        .height(7)
        .color(this.logFor(habit.id).reward.targetMet ? '#2FA36B' : '#176B87')
        .backgroundColor('#E7ECF2')
        .margin({ top: 12 })

      if (habit.type === HabitType.Vocab) {
        Row() {
          this.NumberInput('新词', `${this.logFor(habit.id).newCount}`, (value: string) => {
            this.patchLog(habit.id, 'newCount', value)
          })
          this.NumberInput('复习', `${this.logFor(habit.id).reviewCount}`, (value: string) => {
            this.patchLog(habit.id, 'reviewCount', value)
          })
        }
        .margin({ top: 12 })
      } else if (habit.id === 'study') {
        Row() {
          this.NumberInput('小时', `${Math.floor(this.logFor(habit.id).amount / 60)}`, (value: string) => {
            this.patchStudyTime('hours', value)
          })
          this.NumberInput('分钟', `${this.logFor(habit.id).amount % 60}`, (value: string) => {
            this.patchStudyTime('minutes', value)
          })
        }
        .margin({ top: 12 })
      } else if (habit.type === HabitType.Duration || habit.type === HabitType.Count) {
        Row() {
          this.NumberInput(habit.unit, `${this.logFor(habit.id).amount}`, (value: string) => {
            this.patchLog(habit.id, 'amount', value)
          })
        }
        .margin({ top: 12 })
      } else if (habit.id === 'wall_stand') {
        Row() {
          this.StateButton(habit.id, CompletionState.Done, '完成')
          this.StateButton(habit.id, CompletionState.None, '未完成')
        }
        .margin({ top: 12 })
      } else {
        Row() {
          this.StateButton(habit.id, CompletionState.Done, '完成')
          this.StateButton(habit.id, CompletionState.Rest, '休息日')
          this.StateButton(habit.id, CompletionState.None, '未完成')
        }
        .margin({ top: 12 })
      }

      if (this.logFor(habit.id).reward.randomDropLabel.length > 0) {
        Text(this.logFor(habit.id).reward.randomDropLabel)
          .fontSize(12)
          .fontColor('#0F766E')
          .margin({ top: 8 })
          .width('100%')
      }
    }
    .padding(12)
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
    .borderColor('#E1E7EF')
    .borderWidth(1)
    .margin({ bottom: 10 })
    .shadow({ radius: 8, color: '#0F000000', offsetX: 0, offsetY: 3 })
  }

  @Builder
  NumberInput(label: string, value: string, onChange: (value: string) => void) {
    Column() {
      Text(label)
        .fontSize(12)
        .fontColor('#667085')
        .margin({ bottom: 6 })
      TextInput({ text: value })
        .type(InputType.Number)
        .height(40)
        .fontSize(16)
        .fontColor('#0F172A')
        .backgroundColor('#F5F7FA')
        .borderColor('#E1E7EF')
        .borderWidth(1)
        .borderRadius(8)
        .onChange(onChange)
    }
    .layoutWeight(1)
    .margin({ right: 8 })
  }

  @Builder
  StateButton(habitId: string, state: CompletionState, label: string) {
    Button(label)
      .height(38)
      .layoutWeight(1)
      .margin({ right: 8 })
      .fontSize(14)
      .backgroundColor(this.logFor(habitId).completion === state ? '#176B87' : '#F5F7FA')
      .fontColor(this.logFor(habitId).completion === state ? '#FFFFFF' : '#475467')
      .onClick(() => {
        this.patchLog(habitId, 'completion', state)
      })
  }

  @Builder
  RewardPill(log: DailyLog) {
    Column() {
      Text(log.reward.targetMet ? '已达标' : '进行中')
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(log.reward.targetMet ? '#067647' : '#667085')
      Text(`+${this.formatReward(logTotalXp(log))} EXP / +${this.formatReward(logTotalCoins(log))} 金币`)
        .fontSize(11)
        .fontColor('#667085')
        .margin({ top: 2 })
    }
    .padding({ left: 9, right: 9, top: 6, bottom: 6 })
    .backgroundColor(log.reward.targetMet ? '#DFF6EA' : '#F5F7FA')
    .borderColor(log.reward.targetMet ? '#A7E3BF' : '#E1E7EF')
    .borderWidth(1)
    .borderRadius(8)
  }

  @Builder
  SkillView() {
    Scroll() {
      Column() {
        Text('技能树')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
          .width('100%')
          .margin({ bottom: 12 })

        ForEach(this.appState.habits, (habit: Habit) => {
          this.SkillCard(habit)
        }, (habit: Habit): string => habit.id)
      }
      .padding(16)
      .padding({ bottom: 92 })
    }
    .layoutWeight(1)
  }

  @Builder
  SummaryView() {
    Scroll() {
      Column() {
        Text('阶段总结')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
          .width('100%')
        Text('按自然周、自然月、自然年统计，偏向看趋势，不做复杂报表。')
          .fontSize(12)
          .fontColor('#667085')
          .margin({ top: 4, bottom: 12 })
          .width('100%')

        this.SummaryPeriodCard('week')
        this.SummaryPeriodCard('month')
        this.SummaryPeriodCard('year')
      }
      .padding(16)
      .padding({ bottom: 92 })
    }
    .layoutWeight(1)
  }

  @Builder
  SummaryPeriodCard(period: string) {
    Column() {
      Row() {
        Column() {
          Text(this.periodLabel(period))
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#0F172A')
          Text(this.periodHeadline(period))
            .fontSize(12)
            .fontColor('#176B87')
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(`强项 ${this.strongestHabit(period)}`)
          .fontSize(12)
          .fontColor('#475467')
          .padding({ left: 9, right: 9, top: 6, bottom: 6 })
          .backgroundColor('#F5F7FA')
          .borderRadius(8)
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        this.SummaryMetric('记录', `${this.periodRecordDays(period)}天`)
        this.SummaryMetric('达标', `${this.periodTargetMetCount(period)}次`)
        this.SummaryMetric('全清', `${this.periodAllClearDays(period)}天`)
      }
      .width('100%')
      .margin({ bottom: 8 })

      Row() {
        this.SummaryMetric('累计时长', this.formatMinutes(this.periodMinutes(period)))
        this.SummaryMetric('词汇量', `${this.periodWords(period)}词`)
        this.SummaryMetric('完成项', `${this.periodDoneTimes(period)}次`)
      }
      .width('100%')
      .margin({ bottom: 8 })

      Row() {
        this.SummaryMetric('EXP', this.formatReward(this.periodXp(period)))
        this.SummaryMetric('金币', `+${this.formatReward(this.periodCoins(period))}`)
        this.SummaryMetric('娱乐预算', `${Math.floor(this.periodCoins(period) / 10)}元`)
      }
      .width('100%')
    }
    .padding(16)
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
    .borderColor('#E1E7EF')
    .borderWidth(1)
    .margin({ bottom: 12 })
  }

  @Builder
  SummaryMetric(label: string, value: string) {
    Column() {
      Text(value)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor('#0F172A')
      Text(label)
        .fontSize(10)
        .fontColor('#667085')
        .margin({ top: 3 })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .padding({ left: 8, top: 8, bottom: 8 })
    .margin({ right: 6 })
    .backgroundColor('#F8FAFC')
    .borderColor('#E1E7EF')
    .borderWidth(1)
    .borderRadius(8)
  }

  @Builder
  AchievementView() {
    Scroll() {
      Column() {
        Text('成就')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
          .width('100%')
        Text(`已解锁 ${this.unlockedAchievementCount()}/${this.totalAchievementCount()} · 当前连续 ${this.currentStreak()} 天`)
          .fontSize(12)
          .fontColor('#667085')
          .margin({ top: 4, bottom: 14 })
          .width('100%')

        this.SectionHeader('热力图', '总览 + 各习惯近半年')
        this.YearHeatmap('总览热力图', '近半年 · 颜色越深，代表当天完成任务或获得 EXP 越多', '')
        ForEach(this.appState.habits.filter((habit: Habit): boolean => habit.active), (habit: Habit) => {
          this.YearHeatmap(habit.name, `${this.habitYearRecordDays(habit.id)}天有记录 · ${this.habitYearTitle(habit.id)} · ${this.habitYearValue(habit.id)}`, habit.id)
        }, (habit: Habit): string => `heat-${habit.id}`)

        this.SectionHeader('阶段总结', '周 / 月 / 年')
        this.SummaryPeriodCard('week')
        this.SummaryPeriodCard('month')
        this.SummaryPeriodCard('year')

        this.SectionHeader('成就', '解锁项')

        Row() {
          this.AchievementBadge('初次记录', '任意一天开始打卡', this.yearlyRecordDays() >= 1)
          this.AchievementBadge('三日不断', '连续记录 3 天', this.currentStreak() >= 3)
        }
        .width('100%')
        .margin({ bottom: 8 })

        Row() {
          this.AchievementBadge('七日不断', '连续记录 7 天', this.currentStreak() >= 7)
          this.AchievementBadge('首次全清', '完成一次全部日目标', this.allClearCount() >= 1)
        }
        .width('100%')
        .margin({ bottom: 8 })

        Row() {
          this.AchievementBadge('全清三日', '累计全清 3 天', this.allClearCount() >= 3)
          this.AchievementBadge('爆发日', '单日达到 100 EXP', this.bestDayXp() >= 100)
        }
        .width('100%')
        .margin({ bottom: 8 })

        Row() {
          this.AchievementBadge('本周学习', '本周学习满 28 小时', this.weeklyProgressFor('study') >= 1680)
          this.AchievementBadge('站墙周课', '本周站墙 5 次', this.weeklyDoneCountFor('wall_stand') >= 5)
        }
        .width('100%')
        .margin({ bottom: 8 })
      }
      .padding(16)
      .padding({ bottom: 92 })
    }
    .layoutWeight(1)
  }

  @Builder
  SectionHeader(title: string, subtitle: string) {
    Row() {
      Column() {
        Text(title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
        Text(subtitle)
          .fontSize(11)
          .fontColor('#667085')
          .margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .margin({ top: 8, bottom: 10 })
  }

  @Builder
  YearStat(label: string, value: string) {
    Column() {
      Text(value)
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor('#0F172A')
      Text(label)
        .fontSize(11)
        .fontColor('#667085')
        .margin({ top: 3 })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .padding({ left: 10, right: 10, top: 9, bottom: 9 })
    .margin({ right: 8 })
    .backgroundColor('#F8FAFC')
    .borderRadius(8)
    .borderColor('#E1E7EF')
    .borderWidth(1)
  }

  @Builder
  AchievementBadge(title: string, desc: string, unlocked: boolean) {
    Column() {
      Text(title)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .fontColor(unlocked ? '#0F172A' : '#98A2B3')
      Text(desc)
        .fontSize(11)
        .fontColor(unlocked ? '#667085' : '#B4BBC6')
        .margin({ top: 4 })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .height(62)
    .padding({ left: 10, right: 8, top: 9, bottom: 8 })
    .margin({ right: 8 })
    .backgroundColor(unlocked ? '#F0FAF5' : '#F5F7FA')
    .borderColor(unlocked ? '#9AD8B5' : '#E1E7EF')
    .borderWidth(1)
    .borderRadius(8)
  }

  @Builder
  YearHeatmap(title: string, subtitle: string, habitId: string) {
    Column() {
      Row() {
        Column() {
          Text(title)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#0F172A')
          Text(subtitle)
            .fontSize(11)
            .fontColor('#667085')
            .margin({ top: 3 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Scroll() {
          Row() {
            ForEach(this.heatmapWeeks(), (week: number) => {
              Column() {
                Text(this.heatmapMonthLabel(week))
                  .fontSize(8)
                  .fontColor('#98A2B3')
                  .height(12)
                  .width(28)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Clip })
                ForEach(this.heatmapDays(), (day: number) => {
                  this.HeatCell(this.heatmapDate(week, day), habitId)
                }, (day: number): string => `${week}-${day}-${habitId}`)
              }
              .width(12)
            }, (week: number): string => `${week}-${habitId}`)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .initialOffset({ xOffset: 9999, yOffset: 0 })
        .height(98)
        .layoutWeight(1)
      }
      .width('100%')
      .height(98)

      Row() {
        Text('少')
          .fontSize(11)
          .fontColor('#98A2B3')
        this.LegendCell(habitId, 1)
        this.LegendCell(habitId, 2)
        this.LegendCell(habitId, 3)
        this.LegendCell(habitId, 4)
        Text('多')
          .fontSize(11)
          .fontColor('#98A2B3')
          .margin({ left: 4 })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .padding({ left: 10, right: 10, top: 14, bottom: 14 })
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
    .borderColor('#E1E7EF')
    .borderWidth(1)
    .margin({ bottom: 12 })
  }

  @Builder
  LegendCell(habitId: string, level: number) {
    Text('')
      .width(4)
      .height(4)
      .backgroundColor(habitId.length === 0 ? ['#BFDDE4', '#6FAFC1', '#2F829B', '#176B87'][level - 1] : this.habitHeatLevelColor(habitId, level))
      .borderRadius(2)
      .margin({ left: 1 })
  }

  @Builder
  HeatCell(date: string, habitId: string) {
    Text('')
      .width(10)
      .height(10)
      .backgroundColor(habitId.length === 0 ? this.heatColor(date) : this.habitHeatColor(habitId, date))
      .borderRadius(2)
      .margin({ bottom: 2 })
  }

  @Builder
  SkillCard(habit: Habit) {
    Column() {
      Row() {
        Text(habit.name)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
        Blank()
        Text(`Lv.${this.skillFor(habit.id).level}`)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#176B87')
      }
      .width('100%')

      Progress({
        value: this.skillFor(habit.id).skillXp % 300,
        total: 300,
        type: ProgressType.Linear
      })
        .width('100%')
        .height(8)
        .color('#176B87')
        .backgroundColor('#E7ECF2')
        .margin({ top: 12, bottom: 10 })

      ForEach(this.appState.skillNodes.filter((node: SkillNode): boolean => node.habitId === habit.id), (node: SkillNode) => {
        Text(`${this.skillFor(habit.id).unlockedNodeIds.includes(node.id) ? '已解锁' : `Lv.${node.levelRequired}`}  ${node.title}：${node.description}`)
          .fontSize(13)
          .fontColor(this.skillFor(habit.id).unlockedNodeIds.includes(node.id) ? '#067647' : '#667085')
          .width('100%')
          .margin({ top: 4 })
      }, (node: SkillNode): string => node.id)
    }
    .padding(16)
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
    .borderColor('#E1E7EF')
    .borderWidth(1)
    .margin({ bottom: 10 })
  }

  @Builder
  WeekView() {
    Scroll() {
      Column() {
        Text('本周任务')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
          .width('100%')
          .margin({ bottom: 12 })

        ForEach(this.appState.weeklyTasks, (task: WeeklyTask) => {
          Column() {
            Row() {
              Text(task.title)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#0F172A')
                .layoutWeight(1)
              Text(this.weeklyTaskProgressText(task))
                .fontSize(13)
                .fontColor(task.completed ? '#067647' : '#667085')
            }
            .width('100%')
            Progress({ value: Math.min(task.progress, task.target), total: task.target, type: ProgressType.Linear })
              .width('100%')
              .height(8)
              .color('#7A5AF8')
              .backgroundColor('#E7ECF2')
              .margin({ top: 10 })
            Text(`奖励 +${task.rewardXp} EXP / +${task.rewardCoins} 金币`)
              .fontSize(12)
              .fontColor('#667085')
              .margin({ top: 8 })
              .width('100%')
          }
          .padding(16)
          .width('100%')
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
          .borderColor('#E1E7EF')
          .borderWidth(1)
          .margin({ bottom: 10 })
        }, (task: WeeklyTask): string => task.id)
      }
      .padding(16)
      .padding({ bottom: 92 })
    }
    .layoutWeight(1)
  }

  @Builder
  CoinView() {
    Scroll() {
      Column() {
        Text('金币与娱乐预算')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
          .width('100%')

        Column() {
          Text(`${this.formatReward(this.appState.profile.coinBalance)} 金币`)
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor('#0F172A')
          Text(`当前可兑换 ${Math.floor(this.appState.profile.coinBalance / 10)} 元娱乐预算`)
            .fontSize(14)
            .fontColor('#667085')
            .margin({ top: 6 })
          Row() {
            TextInput({ text: this.redeemYuan, placeholder: '兑换金额' })
              .type(InputType.Number)
              .height(42)
              .layoutWeight(1)
              .fontColor('#0F172A')
              .backgroundColor('#F5F7FA')
              .borderColor('#E1E7EF')
              .borderWidth(1)
              .borderRadius(8)
              .onChange((value: string) => {
                this.redeemYuan = value
              })
            Button('兑换')
              .height(42)
              .margin({ left: 10 })
              .backgroundColor('#176B87')
              .onClick(() => {
                this.redeem()
              })
          }
          .margin({ top: 16 })
        }
        .padding(18)
        .width('100%')
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .borderColor('#E1E7EF')
        .borderWidth(1)
        .margin({ top: 12, bottom: 12 })

        Column() {
          Text('经验金币规则')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#0F172A')
            .width('100%')
            .margin({ bottom: 10 })
          this.RuleRow('基础收益', '一个每日目标量 = 20 EXP 和 20 金币；完成一半得 10，完成 99% 得 19.8，超出目标继续线性增长')
          this.RuleRow('学习', '学习按 4 小时 = 20 EXP 和 20 金币计算，不设每日达标奖励')
          this.RuleRow('每日目标', '达到当日目标后，额外获得 10 EXP 和 10 金币，鼓励完整闭环')
          this.RuleRow('周任务', '完成每个周任务，额外获得 40 EXP 和 40 金币')
          this.RuleRow('比例', 'EXP 和金币始终 1:1；获得多少 EXP，就同步获得多少金币')
          this.RuleRow('EXP', 'EXP 只用于等级和技能进度，不可消费')
          this.RuleRow('金币', '金币可以兑换娱乐预算，10 金币 = 1 元')
          this.RuleRow('休息日', '休息日只做记录，不算完成，也不给 EXP 或金币')
          this.RuleRow('全清', '全清只用于成就和周任务统计，不再额外发奖励')
          this.RuleRow('兑换', '10 金币 = 1 元娱乐预算，用来限制冲动消费')
        }
        .padding(16)
        .width('100%')
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .borderColor('#E1E7EF')
        .borderWidth(1)
        .margin({ bottom: 12 })

        Text('金币流水')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
          .width('100%')
          .margin({ bottom: 8 })

        ForEach(this.appState.coinTransactions, (tx: CoinTransaction) => {
          Row() {
            Text(tx.label)
              .fontSize(14)
              .fontColor('#0F172A')
              .layoutWeight(1)
            Text(`${tx.amount > 0 ? '+' : ''}${this.formatReward(tx.amount)}`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(tx.amount > 0 ? '#047857' : '#B91C1C')
          }
          .padding(14)
          .width('100%')
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
          .borderColor('#E1E7EF')
          .borderWidth(1)
          .margin({ bottom: 8 })
        }, (tx: CoinTransaction): string => tx.id)
      }
      .padding(16)
      .padding({ bottom: 92 })
    }
    .layoutWeight(1)
  }

  @Builder
  RuleRow(title: string, text: string) {
    Row() {
      Text(title)
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor('#176B87')
        .width(68)
      Text(text)
        .fontSize(12)
        .fontColor('#475467')
        .lineHeight(18)
        .layoutWeight(1)
    }
    .width('100%')
    .margin({ bottom: 8 })
  }

  @Builder
  SettingsView() {
    Scroll() {
      Column() {
        Text('设置')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
          .width('100%')
          .margin({ bottom: 12 })

        Column() {
          Text('第一版状态')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#0F172A')
            .width('100%')
          Text('当前已实现本地打卡、奖励计算、技能树、周任务和金币兑换。Supabase 登录与云同步接口已预留，填入项目配置后继续接入。')
            .fontSize(14)
            .fontColor('#475467')
            .lineHeight(22)
            .margin({ top: 8 })
        }
        .padding(16)
        .backgroundColor('#FFFFFF')
        .borderRadius(8)
        .borderColor('#E1E7EF')
        .borderWidth(1)
        .width('100%')

        Text('默认习惯')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
          .width('100%')
          .margin({ top: 18, bottom: 8 })

        ForEach(this.appState.habits, (habit: Habit) => {
          Row() {
            Text(habit.name)
              .fontSize(14)
              .fontColor('#0F172A')
              .layoutWeight(1)
            Text(this.targetText(habit))
              .fontSize(12)
              .fontColor('#667085')
          }
          .padding(14)
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
          .borderColor('#E1E7EF')
          .borderWidth(1)
          .width('100%')
          .margin({ bottom: 8 })
        }, (habit: Habit): string => habit.id)
      }
      .padding(16)
      .padding({ bottom: 92 })
    }
    .layoutWeight(1)
  }

  @Builder
  TabBar() {
    Row() {
      this.TabButton('今日', 'today')
      this.TabButton('成就', 'achievements')
      this.TabButton('技能', 'skills')
      this.TabButton('周', 'week')
      this.TabButton('金币', 'coins')
    }
    .height(74)
    .padding({ left: 10, right: 10, top: 8, bottom: 10 })
    .backgroundColor('#FFFFFF')
    .borderColor('#E1E7EF')
    .borderWidth({ top: 1 })
  }

  @Builder
  TabButton(label: string, tab: string) {
    Button(label)
      .layoutWeight(1)
      .height(42)
      .margin({ left: 3, right: 3 })
      .fontSize(12)
      .backgroundColor(this.selectedTab === tab ? '#176B87' : '#FFFFFF')
      .fontColor(this.selectedTab === tab ? '#FFFFFF' : '#667085')
      .onClick(() => {
        this.selectedTab = tab
      })
  }

  private targetText(habit: Habit): string {
    if (habit.type === HabitType.Vocab) {
      return `目标 ${habit.targetNewCount} 新词 + ${habit.targetReviewCount} 复习`;
    }
    if (habit.type === HabitType.Completion) {
      return '目标 完成当日计划；休息日不扣分';
    }
    return `目标 ${habit.targetValue} ${habit.unit}`;
  }
}
