# Bildirim kurulumu

Mobil istemci `expo-notifications` için izin/token akışını bağlamaya hazırdır. Gerçek gönderim için Supabase Edge Function ve Expo access token gereklidir. `send-rent-reminders` fonksiyonu günlük UTC cron ile çalıştırılmalı, `Europe/Istanbul` yerel saat filtresi uygulanmalı ve `device_push_tokens` içindeki geçersiz tokenlar pasifleştirilmelidir. Service role key yalnızca Supabase Function secret olarak tanımlanır; istemciye eklenmez.

Google ve Apple OAuth sağlayıcıları Supabase Dashboard'da credential girilmeden uygulamada görünür hale getirilmemelidir.
