export interface SupabaseConfig {
  projectUrl: string;
  anonKey: string;
}

export interface AuthSession {
  accessToken: string;
  refreshToken: string;
  userId: string;
  expiresAt: number;
}

export interface SyncRecord {
  table: string;
  clientId: string;
  payload: string;
  updatedAt: number;
}

export class SupabaseClient {
  private config: SupabaseConfig;
  private session: AuthSession | null = null;

  constructor(config: SupabaseConfig) {
    this.config = config;
  }

  setSession(session: AuthSession): void {
    this.session = session;
  }

  hasConfig(): boolean {
    return this.config.projectUrl.length > 0 && this.config.anonKey.length > 0;
  }

  isSignedIn(): boolean {
    return this.session !== null && this.session.accessToken.length > 0;
  }

  async requestEmailOtp(email: string): Promise<void> {
    if (!this.hasConfig()) {
      throw new Error('Supabase config is missing.');
    }
    if (email.trim().length === 0) {
      throw new Error('Email is required.');
    }
    // TODO: Call Supabase Auth OTP endpoint after projectUrl and anonKey are configured.
  }

  async verifyEmailOtp(email: string, token: string): Promise<AuthSession> {
    if (!this.hasConfig()) {
      throw new Error('Supabase config is missing.');
    }
    if (email.trim().length === 0 || token.trim().length === 0) {
      throw new Error('Email and token are required.');
    }
    // TODO: Exchange OTP for a Supabase session.
    throw new Error('Supabase OTP verification is not implemented yet.');
  }

  async push(records: SyncRecord[]): Promise<void> {
    if (!this.isSignedIn()) {
      throw new Error('User is not signed in.');
    }
    if (records.length === 0) {
      return;
    }
    // TODO: Upsert records through Supabase PostgREST with RLS enabled.
  }
}
