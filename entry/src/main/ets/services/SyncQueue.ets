import { AppState } from '../models/HabitModels';
import { SupabaseClient, SyncRecord } from './SupabaseClient';

export class SyncQueue {
  private pending: SyncRecord[] = [];

  enqueueState(state: AppState): void {
    this.pending.push({
      table: 'daily_logs',
      clientId: `state-${state.currentDate}-${state.lastUpdatedAt}`,
      payload: JSON.stringify(state),
      updatedAt: state.lastUpdatedAt
    });
  }

  pendingCount(): number {
    return this.pending.length;
  }

  async flush(client: SupabaseClient): Promise<void> {
    if (this.pending.length === 0) {
      return;
    }
    const records = [...this.pending];
    await client.push(records);
    this.pending = [];
  }
}
