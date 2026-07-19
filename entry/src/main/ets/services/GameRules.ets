import {
  AppState,
  CoinTransaction,
  CompletionState,
  DailyLog,
  DailyReward,
  Habit,
  HabitSkill,
  HabitType,
  Profile,
  Redemption,
  SkillNode,
  WeeklyTask
} from '../models/HabitModels';

const LEVEL_XP: number = 500;
const SKILL_LEVEL_XP: number = 300;
const TARGET_BASE_REWARD: number = 20;
const DAILY_TARGET_BONUS: number = 10;
const STUDY_BASELINE_MINUTES: number = 240;
const WEEKLY_TASK_REWARD: number = 40;

export function todayKey(): string {
  const date = new Date();
  const year = date.getFullYear();
  const month = `${date.getMonth() + 1}`.padStart(2, '0');
  const day = `${date.getDate()}`.padStart(2, '0');
  return `${year}-${month}-${day}`;
}

export function createInitialAppState(dateKey: string = todayKey()): AppState {
  const habits = createDefaultHabits();
  return {
    profile: createProfile(),
    habits,
    logs: habits.map((habit: Habit): DailyLog => createEmptyLog(habit.id, dateKey)),
    skills: habits.map((habit: Habit): HabitSkill => createSkill(habit.id)),
    skillNodes: createSkillNodes(),
    weeklyTasks: createWeeklyTasks(),
    coinTransactions: [],
    redemptions: [],
    currentDate: dateKey,
    lastUpdatedAt: Date.now()
  };
}

export function createProfile(): Profile {
  return {
    name: '自律冒险者',
    title: '初心者',
    totalXp: 0,
    level: 1,
    coinBalance: 0,
    redeemedYuan: 0
  };
}

export function createDefaultHabits(): Habit[] {
  return [
    {
      id: 'english',
      name: '英语单词',
      type: HabitType.Vocab,
      unit: '词',
      active: true,
      targetValue: 0,
      targetNewCount: 15,
      targetReviewCount: 45
    },
    {
      id: 'japanese',
      name: '日语单词',
      type: HabitType.Vocab,
      unit: '词',
      active: true,
      targetValue: 0,
      targetNewCount: 5,
      targetReviewCount: 30
    },
    {
      id: 'guitar',
      name: '吉他',
      type: HabitType.Duration,
      unit: '分钟',
      active: true,
      targetValue: 20,
      targetNewCount: 0,
      targetReviewCount: 0
    },
    {
      id: 'reading',
      name: '阅读',
      type: HabitType.Duration,
      unit: '分钟',
      active: true,
      targetValue: 30,
      targetNewCount: 0,
      targetReviewCount: 0
    },
    {
      id: 'fitness',
      name: '健身',
      type: HabitType.Completion,
      unit: '次',
      active: true,
      targetValue: 1,
      targetNewCount: 0,
      targetReviewCount: 0
    },
    {
      id: 'study',
      name: '学习',
      type: HabitType.Duration,
      unit: '分钟',
      active: true,
      targetValue: 0,
      targetNewCount: 0,
      targetReviewCount: 0
    },
    {
      id: 'wall_stand',
      name: '站墙',
      type: HabitType.Completion,
      unit: '次',
      active: true,
      targetValue: 1,
      targetNewCount: 0,
      targetReviewCount: 0
    }
  ];
}

export function createEmptyLog(habitId: string, dateKey: string): DailyLog {
  return {
    id: `${dateKey}-${habitId}`,
    habitId,
    date: dateKey,
    newCount: 0,
    reviewCount: 0,
    amount: 0,
    completion: CompletionState.None,
    note: '',
    updatedAt: Date.now(),
    synced: false,
    reward: emptyReward()
  };
}

export function emptyReward(): DailyReward {
  return {
    baseXp: 0,
    targetBonusXp: 0,
    clearBonusXp: 0,
    passiveBonusXp: 0,
    randomBonusXp: 0,
    targetBonusCoins: 0,
    clearBonusCoins: 0,
    passiveBonusCoins: 0,
    randomBonusCoins: 0,
    targetMet: false,
    randomDropLabel: ''
  };
}

export function createSkill(habitId: string): HabitSkill {
  return {
    habitId,
    skillXp: 0,
    level: 1,
    unlockedNodeIds: []
  };
}

export function createSkillNodes(): SkillNode[] {
  return [
    node('english-3', 'english', 3, '词汇余韵', '英语连续记录进入稳定期'),
    node('english-5', 'english', 5, '记忆回路', '英语词汇积累形成长期轨迹'),
    node('japanese-3', 'japanese', 3, '假名节奏', '日语连续记录进入稳定期'),
    node('japanese-5', 'japanese', 5, '复习回路', '日语复习形成长期轨迹'),
    node('guitar-3', 'guitar', 3, '稳定节拍', '吉他练习进入稳定期'),
    node('reading-3', 'reading', 3, '专注书签', '阅读记录进入稳定期'),
    node('fitness-3', 'fitness', 3, '训练惯性', '健身完成进入稳定期'),
    node('fitness-5', 'fitness', 5, '恢复意识', '能区分训练日与休息日'),
    node('study-3', 'study', 3, '稳定投入', '学习记录形成可见轨迹'),
    node('wall-3', 'wall_stand', 3, '体态校准', '站墙记录进入稳定期')
  ];
}

function node(id: string, habitId: string, levelRequired: number, title: string, description: string): SkillNode {
  return { id, habitId, levelRequired, title, description };
}

export function createWeeklyTasks(): WeeklyTask[] {
  return [
    task('weekly-english-new', '本周英语新词 75 个', 'english', 75, WEEKLY_TASK_REWARD),
    task('weekly-japanese-review', '本周日语复习 150 个', 'japanese', 150, WEEKLY_TASK_REWARD),
    task('weekly-reading', '本周阅读 180 分钟', 'reading', 180, WEEKLY_TASK_REWARD),
    task('weekly-fitness', '本周健身完成 3 次', 'fitness', 3, WEEKLY_TASK_REWARD),
    task('weekly-study', '本周学习 28 小时', 'study', 1680, WEEKLY_TASK_REWARD),
    task('weekly-wall', '本周站墙 5 次', 'wall_stand', 5, WEEKLY_TASK_REWARD),
    task('weekly-clear', '本周全清 3 天', 'all-clear', 3, WEEKLY_TASK_REWARD)
  ];
}

function task(id: string, title: string, habitId: string, target: number, reward: number): WeeklyTask {
  return { id, title, habitId, target, progress: 0, rewardXp: reward, rewardCoins: reward, completed: false };
}

export function updateLog(state: AppState, habitId: string, field: string, value: number | string): AppState {
  const next = cloneState(state);
  const log = findOrCreateLog(next, habitId);
  if (field === 'newCount') {
    log.newCount = toNonNegativeInt(value);
  } else if (field === 'reviewCount') {
    log.reviewCount = toNonNegativeInt(value);
  } else if (field === 'amount') {
    log.amount = toNonNegativeInt(value);
  } else if (field === 'completion') {
    log.completion = `${value}` as CompletionState;
  }
  log.updatedAt = Date.now();
  log.synced = false;
  next.lastUpdatedAt = log.updatedAt;
  return recalculate(next);
}

export function redeemEntertainmentBudget(state: AppState, yuan: number): AppState {
  const next = cloneState(state);
  const cleanYuan = Math.max(0, Math.floor(yuan));
  const coinsNeeded = cleanYuan * 10;
  if (cleanYuan <= 0 || next.profile.coinBalance < coinsNeeded) {
    return next;
  }
  next.profile.coinBalance -= coinsNeeded;
  next.profile.redeemedYuan += cleanYuan;
  const id = `${Date.now()}`;
  const redemption: Redemption = {
    id,
    date: next.currentDate,
    yuan: cleanYuan,
    coinsSpent: coinsNeeded
  };
  const tx: CoinTransaction = {
    id: `redeem-${id}`,
    date: next.currentDate,
    label: `兑换娱乐预算 ${cleanYuan} 元`,
    amount: -coinsNeeded
  };
  next.redemptions.unshift(redemption);
  next.coinTransactions.unshift(tx);
  next.lastUpdatedAt = Date.now();
  return next;
}

export function addHabit(state: AppState, habit: Habit): AppState {
  const next = cloneState(state);
  next.habits.push(habit);
  next.logs.push(createEmptyLog(habit.id, next.currentDate));
  next.skills.push(createSkill(habit.id));
  next.lastUpdatedAt = Date.now();
  return recalculate(next);
}

export function ensureTodayState(state: AppState, dateKey: string = todayKey()): AppState {
  const next = cloneState(state);
  mergeDefaultDefinitions(next, dateKey);
  next.currentDate = dateKey;
  next.habits.forEach((habit: Habit): void => {
    const exists = next.logs.some((log: DailyLog): boolean => log.habitId === habit.id && log.date === dateKey);
    if (!exists) {
      next.logs.push(createEmptyLog(habit.id, dateKey));
    }
  });
  return recalculate(next);
}

export function recalculate(state: AppState): AppState {
  const next = cloneState(state);
  const activeHabits = next.habits.filter((habit: Habit): boolean => habit.active);
  const dailyTargetHabits = activeHabits.filter((habit: Habit): boolean => hasDailyTarget(habit));

  next.logs.forEach((log: DailyLog): void => {
    const habit = next.habits.find((item: Habit): boolean => item.id === log.habitId);
    if (!habit || !habit.active) {
      log.reward = emptyReward();
      return;
    }
    log.reward = calculateReward(habit, log);
  });

  const allClearDates = collectAllClearDates(next, dailyTargetHabits);

  refreshProfile(next);
  refreshSkills(next);
  refreshWeeklyTasks(next, allClearDates);
  refreshCoinTransactions(next);
  return next;
}

export function logTotalXp(log: DailyLog): number {
  return roundReward(log.reward.baseXp + log.reward.targetBonusXp + log.reward.clearBonusXp +
    log.reward.passiveBonusXp + log.reward.randomBonusXp);
}

export function logTotalCoins(log: DailyLog): number {
  return logTotalXp(log);
}

export function levelFromXp(xp: number): number {
  return Math.floor(xp / LEVEL_XP) + 1;
}

export function skillLevelFromXp(xp: number): number {
  return Math.floor(xp / SKILL_LEVEL_XP) + 1;
}

export function titleFromLevel(level: number): string {
  if (level >= 20) {
    return '长期主义者';
  }
  if (level >= 10) {
    return '习惯修行者';
  }
  if (level >= 5) {
    return '稳定执行者';
  }
  return '初心者';
}

export function nextLevelRemainingXp(totalXp: number): number {
  const nextLevelXp = levelFromXp(totalXp) * LEVEL_XP;
  return nextLevelXp - totalXp;
}

function calculateReward(habit: Habit, log: DailyLog): DailyReward {
  const reward = emptyReward();
  if (habit.type === HabitType.Vocab) {
    reward.baseXp = ratioReward(vocabProgressRatio(habit, log));
    reward.targetMet = log.newCount >= habit.targetNewCount && log.reviewCount >= habit.targetReviewCount;
  } else if (habit.type === HabitType.Duration || habit.type === HabitType.Count) {
    if (habit.id === 'study') {
      reward.baseXp = ratioReward(log.amount / STUDY_BASELINE_MINUTES);
      reward.targetMet = false;
    } else {
      reward.baseXp = ratioReward(habit.targetValue > 0 ? log.amount / habit.targetValue : 0);
      reward.targetMet = log.amount >= habit.targetValue;
    }
  } else if (habit.type === HabitType.Completion) {
    reward.baseXp = log.completion === CompletionState.Done ? TARGET_BASE_REWARD : 0;
    reward.targetMet = log.completion === CompletionState.Done;
  }

  if (reward.targetMet) {
    reward.targetBonusXp = DAILY_TARGET_BONUS;
    reward.targetBonusCoins = DAILY_TARGET_BONUS;
  }
  return reward;
}

function ratioReward(ratio: number): number {
  return roundReward(Math.max(0, ratio) * TARGET_BASE_REWARD);
}

function vocabProgressRatio(habit: Habit, log: DailyLog): number {
  let ratioSum = 0;
  let ratioCount = 0;
  if (habit.targetNewCount > 0) {
    ratioSum += log.newCount / habit.targetNewCount;
    ratioCount++;
  }
  if (habit.targetReviewCount > 0) {
    ratioSum += log.reviewCount / habit.targetReviewCount;
    ratioCount++;
  }
  return ratioCount > 0 ? ratioSum / ratioCount : 0;
}

function roundReward(value: number): number {
  return Math.round(value * 10) / 10;
}

function hasDailyTarget(habit: Habit): boolean {
  return habit.id !== 'study';
}

function mergeDefaultDefinitions(state: AppState, dateKey: string): void {
  createDefaultHabits().forEach((habit: Habit): void => {
    const exists = state.habits.some((item: Habit): boolean => item.id === habit.id);
    if (!exists) {
      state.habits.push(habit);
      state.logs.push(createEmptyLog(habit.id, dateKey));
      state.skills.push(createSkill(habit.id));
    }
  });

  createSkillNodes().forEach((nodeItem: SkillNode): void => {
    const existing = state.skillNodes.find((item: SkillNode): boolean => item.id === nodeItem.id);
    if (existing) {
      existing.habitId = nodeItem.habitId;
      existing.levelRequired = nodeItem.levelRequired;
      existing.title = nodeItem.title;
      existing.description = nodeItem.description;
    } else {
      state.skillNodes.push(nodeItem);
    }
  });

  createWeeklyTasks().forEach((taskItem: WeeklyTask): void => {
    const existing = state.weeklyTasks.find((item: WeeklyTask): boolean => item.id === taskItem.id);
    if (existing) {
      existing.title = taskItem.title;
      existing.habitId = taskItem.habitId;
      existing.target = taskItem.target;
      existing.rewardXp = taskItem.rewardXp;
      existing.rewardCoins = taskItem.rewardCoins;
    } else {
      state.weeklyTasks.push(taskItem);
    }
  });
}

function findOrCreateLog(state: AppState, habitId: string): DailyLog {
  let log = state.logs.find((item: DailyLog): boolean => item.habitId === habitId && item.date === state.currentDate);
  if (!log) {
    log = createEmptyLog(habitId, state.currentDate);
    state.logs.push(log);
  }
  return log;
}

function collectAllClearDates(state: AppState, activeHabits: Habit[]): string[] {
  const dates: string[] = [];
  state.logs.forEach((log: DailyLog): void => {
    if (!dates.includes(log.date)) {
      dates.push(log.date);
    }
  });
  return dates.filter((date: string): boolean => {
    return activeHabits.length > 0 && activeHabits.every((habit: Habit): boolean => {
      const log = state.logs.find((item: DailyLog): boolean => item.habitId === habit.id && item.date === date);
      return !!log && log.reward.targetMet;
    });
  });
}

function refreshProfile(state: AppState): void {
  const totalXp = state.logs.reduce((sum: number, log: DailyLog): number => sum + logTotalXp(log), 0) +
    state.weeklyTasks.filter((task: WeeklyTask): boolean => task.completed)
      .reduce((sum: number, task: WeeklyTask): number => sum + task.rewardXp, 0);
  const earnedCoins = state.logs.reduce((sum: number, log: DailyLog): number => sum + logTotalCoins(log), 0) +
    state.weeklyTasks.filter((task: WeeklyTask): boolean => task.completed)
      .reduce((sum: number, task: WeeklyTask): number => sum + task.rewardCoins, 0);
  const spentCoins = state.redemptions.reduce((sum: number, item: Redemption): number => sum + item.coinsSpent, 0);
  state.profile.totalXp = roundReward(totalXp);
  state.profile.level = levelFromXp(state.profile.totalXp);
  state.profile.title = titleFromLevel(state.profile.level);
  state.profile.coinBalance = Math.max(0, roundReward(earnedCoins - spentCoins));
}

function refreshSkills(state: AppState): void {
  state.skills.forEach((skill: HabitSkill): void => {
    const habitXp = state.logs
      .filter((log: DailyLog): boolean => log.habitId === skill.habitId)
      .reduce((sum: number, log: DailyLog): number => sum + logTotalXp(log), 0);
    skill.skillXp = roundReward(habitXp);
    skill.level = skillLevelFromXp(habitXp);
    skill.unlockedNodeIds = state.skillNodes
      .filter((node: SkillNode): boolean => node.habitId === skill.habitId && node.levelRequired <= skill.level)
      .map((node: SkillNode): string => node.id);
  });
}

function refreshWeeklyTasks(state: AppState, allClearDates: string[]): void {
  state.weeklyTasks.forEach((task: WeeklyTask): void => {
    if (task.id === 'weekly-english-new') {
      task.progress = sumLogField(state, 'english', 'newCount');
    } else if (task.id === 'weekly-japanese-review') {
      task.progress = sumLogField(state, 'japanese', 'reviewCount');
    } else if (task.id === 'weekly-reading') {
      task.progress = sumLogField(state, 'reading', 'amount');
    } else if (task.id === 'weekly-study') {
      task.progress = sumLogField(state, 'study', 'amount');
    } else if (task.id === 'weekly-fitness') {
      task.progress = state.logs
        .filter((log: DailyLog): boolean => isInCurrentWeek(log.date) && log.habitId === 'fitness' && log.completion === CompletionState.Done)
        .length;
    } else if (task.id === 'weekly-wall') {
      task.progress = state.logs
        .filter((log: DailyLog): boolean => isInCurrentWeek(log.date) && log.habitId === 'wall_stand' && log.completion === CompletionState.Done)
        .length;
    } else if (task.id === 'weekly-clear') {
      task.progress = allClearDates.filter((date: string): boolean => isInCurrentWeek(date)).length;
    }
    task.completed = task.progress >= task.target;
  });
}

function refreshCoinTransactions(state: AppState): void {
  const earningTransactions: CoinTransaction[] = [];
  state.logs.forEach((log: DailyLog): void => {
    const coins = logTotalCoins(log);
    const habit = state.habits.find((item: Habit): boolean => item.id === log.habitId);
    if (coins > 0 && habit) {
      earningTransactions.push({
        id: `earn-${log.id}`,
        date: log.date,
        label: `${habit.name} 奖励`,
        amount: coins
      });
    }
  });
  state.weeklyTasks.forEach((task: WeeklyTask): void => {
    if (task.completed) {
      earningTransactions.push({
        id: `weekly-${task.id}`,
        date: state.currentDate,
        label: task.title,
        amount: task.rewardCoins
      });
    }
  });
  const redemptionTransactions = state.coinTransactions.filter((item: CoinTransaction): boolean => item.amount < 0);
  state.coinTransactions = [...redemptionTransactions, ...earningTransactions];
}

function sumLogField(state: AppState, habitId: string, field: string): number {
  return state.logs
    .filter((log: DailyLog): boolean => isInCurrentWeek(log.date) && log.habitId === habitId)
    .reduce((sum: number, log: DailyLog): number => {
      if (field === 'newCount') {
        return sum + log.newCount;
      }
      if (field === 'reviewCount') {
        return sum + log.reviewCount;
      }
      return sum + log.amount;
    }, 0);
}

function isInCurrentWeek(dateKey: string): boolean {
  const target = new Date(`${dateKey}T00:00:00`);
  const now = new Date();
  const start = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const offset = (start.getDay() + 6) % 7;
  start.setDate(start.getDate() - offset);
  const end = new Date(start);
  end.setDate(start.getDate() + 7);
  return target.getTime() >= start.getTime() && target.getTime() < end.getTime();
}

function toNonNegativeInt(value: number | string): number {
  const parsed = Number(value);
  if (Number.isNaN(parsed) || parsed < 0) {
    return 0;
  }
  return Math.floor(parsed);
}

function cloneState(state: AppState): AppState {
  return JSON.parse(JSON.stringify(state)) as AppState;
}
