export enum HabitType {
  Vocab = 'vocab',
  Count = 'count',
  Duration = 'duration',
  Completion = 'completion'
}

export enum CompletionState {
  None = 'none',
  Done = 'done',
  Rest = 'rest'
}

export interface Profile {
  name: string;
  title: string;
  totalXp: number;
  level: number;
  coinBalance: number;
  redeemedYuan: number;
}

export interface Habit {
  id: string;
  name: string;
  type: HabitType;
  unit: string;
  active: boolean;
  targetValue: number;
  targetNewCount: number;
  targetReviewCount: number;
}

export interface DailyReward {
  baseXp: number;
  targetBonusXp: number;
  clearBonusXp: number;
  passiveBonusXp: number;
  randomBonusXp: number;
  targetBonusCoins: number;
  clearBonusCoins: number;
  passiveBonusCoins: number;
  randomBonusCoins: number;
  targetMet: boolean;
  randomDropLabel: string;
}

export interface DailyLog {
  id: string;
  habitId: string;
  date: string;
  newCount: number;
  reviewCount: number;
  amount: number;
  completion: CompletionState;
  note: string;
  updatedAt: number;
  synced: boolean;
  reward: DailyReward;
}

export interface HabitSkill {
  habitId: string;
  skillXp: number;
  level: number;
  unlockedNodeIds: string[];
}

export interface SkillNode {
  id: string;
  habitId: string;
  levelRequired: number;
  title: string;
  description: string;
}

export interface WeeklyTask {
  id: string;
  title: string;
  habitId: string;
  target: number;
  progress: number;
  rewardXp: number;
  rewardCoins: number;
  completed: boolean;
}

export interface CoinTransaction {
  id: string;
  date: string;
  label: string;
  amount: number;
}

export interface Redemption {
  id: string;
  date: string;
  yuan: number;
  coinsSpent: number;
}

export interface AppState {
  profile: Profile;
  habits: Habit[];
  logs: DailyLog[];
  skills: HabitSkill[];
  skillNodes: SkillNode[];
  weeklyTasks: WeeklyTask[];
  coinTransactions: CoinTransaction[];
  redemptions: Redemption[];
  currentDate: string;
  lastUpdatedAt: number;
}
