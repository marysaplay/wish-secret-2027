-- Включаем расширение для генерации UUID
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- =========================================================================
-- 1. ТАБЛИЦА ПРОФИЛЕЙ ИГРОКОВ (players)
-- =========================================================================
CREATE TABLE IF NOT EXISTS public.players (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    guest_uuid TEXT UNIQUE NOT NULL,
    vk_user_id TEXT,
    yandex_user_id TEXT,
    first_name TEXT NOT NULL DEFAULT 'Мечтательница',
    birth_date TEXT,
    zodiac_key TEXT,
    energy INTEGER NOT NULL DEFAULT 100 CHECK (energy >= 0),
    stardust INTEGER NOT NULL DEFAULT 50 CHECK (stardust >= 0),
    crystals INTEGER NOT NULL DEFAULT 10 CHECK (crystals >= 0),
    max_photo_slots INTEGER NOT NULL DEFAULT 3 CHECK (max_photo_slots >= 3),
    remaining_redesigns INTEGER NOT NULL DEFAULT 2 CHECK (remaining_redesigns >= 0),
    is_watermark_removed BOOLEAN NOT NULL DEFAULT FALSE,
    has_premium_balance_set BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_players_vk_user_id ON public.players (vk_user_id);
CREATE INDEX IF NOT EXISTS idx_players_yandex_user_id ON public.players (yandex_user_id);

-- =========================================================================
-- 2. ТАБЛИЦА ПОДТВЕРЖДЁННЫХ ПОКУПОК (purchases)
-- =========================================================================
CREATE TABLE IF NOT EXISTS public.purchases (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    guest_uuid TEXT NOT NULL REFERENCES public.players (guest_uuid) ON DELETE CASCADE,
    product_id TEXT NOT NULL,
    store_provider TEXT NOT NULL, -- 'vk', 'yandex', 'rustore', 'apple', 'google'
    price_rub INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_purchases_guest_uuid ON public.purchases (guest_uuid);

-- =========================================================================
-- 3. ТАБЛИЦА РЕФЕРАЛЬНОГО СТИКЕР-ПАКА «МАГИЯ КРУГА» (referrals)
-- =========================================================================
CREATE TABLE IF NOT EXISTS public.referrals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    inviter_uuid TEXT NOT NULL,
    invitee_uuid TEXT NOT NULL,
    is_activated BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    -- Один приглашённый игрок может быть засчитан только один раз
    CONSTRAINT uq_referrals_invitee UNIQUE (invitee_uuid),
    CONSTRAINT chk_no_self_referral CHECK (inviter_uuid <> invitee_uuid)
);

CREATE INDEX IF NOT EXISTS idx_referrals_inviter_active
    ON public.referrals (inviter_uuid, is_activated);

-- =========================================================================
-- 4. ТАБЛИЦА АКЦИИ «ТАЙНЫЙ САНТА ЖЕЛАНИЙ» (secret_santa_cards)
-- =========================================================================
CREATE TABLE IF NOT EXISTS public.secret_santa_cards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sender_uuid TEXT NOT NULL,
    gift_sticker_id TEXT NOT NULL,
    is_for_him BOOLEAN NOT NULL DEFAULT TRUE,
    is_opened BOOLEAN NOT NULL DEFAULT FALSE,
    reward_claimed BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_santa_sender_pending
    ON public.secret_santa_cards (sender_uuid, is_opened, reward_claimed);

-- =========================================================================
-- 5. ТРИГГЕР АВТООБНОВЛЕНИЯ ПОЛЯ updated_at
-- =========================================================================
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_players_updated_at ON public.players;
CREATE TRIGGER trg_players_updated_at
    BEFORE UPDATE ON public.players
    FOR EACH ROW
    EXECUTE FUNCTION public.set_updated_at();

-- =========================================================================
-- 6. ПОЛИТИКИ БЕЗОПАСНОСТИ ROW LEVEL SECURITY (RLS)
-- =========================================================================
ALTER TABLE public.players ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.purchases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.referrals ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.secret_santa_cards ENABLE ROW LEVEL SECURITY;

-- Политики для players (создание, чтение и обновление профиля)
CREATE POLICY "Allow anon select players"
    ON public.players FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Allow anon insert players"
    ON public.players FOR INSERT TO anon, authenticated WITH CHECK (true);
CREATE POLICY "Allow anon update players"
    ON public.players FOR UPDATE TO anon, authenticated USING (true) WITH CHECK (true);

-- Политики для purchases (фиксация покупок и просмотр истории)
CREATE POLICY "Allow anon select purchases"
    ON public.purchases FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Allow anon insert purchases"
    ON public.purchases FOR INSERT TO anon, authenticated WITH CHECK (true);

-- Политики для referrals (регистрация перехода и активация после 1-го элемента)
CREATE POLICY "Allow anon select referrals"
    ON public.referrals FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Allow anon insert referrals"
    ON public.referrals FOR INSERT TO anon, authenticated WITH CHECK (true);
CREATE POLICY "Allow anon update referrals"
    ON public.referrals FOR UPDATE TO anon, authenticated USING (true) WITH CHECK (true);

-- Политики для secret_santa_cards (создание открытки, открытие другом и выдача +100 энергии)
CREATE POLICY "Allow anon select santa"
    ON public.secret_santa_cards FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Allow anon insert santa"
    ON public.secret_santa_cards FOR INSERT TO anon, authenticated WITH CHECK (true);
CREATE POLICY "Allow anon update santa"
    ON public.secret_santa_cards FOR UPDATE TO anon, authenticated USING (true) WITH CHECK (true);
