import type { Locale } from '@/lib/copy'

// No push in the browser: requests arrive in Telegram and in the phone app.
export async function registerThisDevice(_channelName: string, _locale: Locale) {}

export async function unregisterThisDevice() {}
