import { Injectable } from '@angular/core';
import { SupabaseClient, createClient } from '@supabase/supabase-js';
import { ambiente } from '../../environments/environment';

@Injectable({ providedIn: 'root' })
export class SupabaseService {
  readonly cliente: SupabaseClient | null = ambiente.chavePublicaSupabase
    ? createClient(ambiente.urlSupabase, ambiente.chavePublicaSupabase, {
        auth: { detectSessionInUrl: true, persistSession: true, autoRefreshToken: true },
      })
    : null;
}
