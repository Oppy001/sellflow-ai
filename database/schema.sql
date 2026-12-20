-- ============================================================================
-- SellFlow AI — Supabase / PostgreSQL Database Schema
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ----------------------------------------------------------------------------
-- 1. Core Tables
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.businesses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    business_type TEXT NOT NULL DEFAULT 'commerce',
    currency TEXT NOT NULL DEFAULT 'NGN',
    timezone TEXT NOT NULL DEFAULT 'Africa/Lagos',
    location TEXT,
    owner_phone TEXT,
    email TEXT,
    settings JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.customers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    phone TEXT NOT NULL,
    name TEXT,
    location TEXT,
    preferences JSONB NOT NULL DEFAULT '{}'::jsonb,
    total_orders INTEGER NOT NULL DEFAULT 0,
    total_spent NUMERIC(12,2) NOT NULL DEFAULT 0,
    last_order_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (business_id, phone)
);

CREATE TABLE IF NOT EXISTS public.conversations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    customer_id UUID NOT NULL REFERENCES public.customers(id) ON DELETE CASCADE,
    channel TEXT NOT NULL DEFAULT 'web_chat',
    status TEXT NOT NULL DEFAULT 'open',
    automation_paused BOOLEAN NOT NULL DEFAULT FALSE,
    state JSONB NOT NULL DEFAULT '{}'::jsonb,
    last_message_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    conversation_id UUID NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
    customer_id UUID NOT NULL REFERENCES public.customers(id) ON DELETE CASCADE,
    direction TEXT NOT NULL,
    channel_message_id TEXT,
    content TEXT NOT NULL,
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    description TEXT,
    category TEXT NOT NULL,
    base_price NUMERIC(12,2) NOT NULL,
    currency TEXT NOT NULL DEFAULT 'NGN',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.product_variants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
    sku TEXT NOT NULL,
    variant_name TEXT NOT NULL,
    attributes JSONB NOT NULL DEFAULT '{}'::jsonb,
    price NUMERIC(12,2) NOT NULL,
    quantity INTEGER NOT NULL DEFAULT 0,
    reserved_quantity INTEGER NOT NULL DEFAULT 0,
    available_quantity INTEGER GENERATED ALWAYS AS (GREATEST(0, quantity - reserved_quantity)) STORED,
    low_stock_threshold INTEGER NOT NULL DEFAULT 2,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (business_id, sku)
);

CREATE TABLE IF NOT EXISTS public.carts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    customer_id UUID NOT NULL REFERENCES public.customers(id) ON DELETE CASCADE,
    conversation_id UUID REFERENCES public.conversations(id) ON DELETE SET NULL,
    status TEXT NOT NULL DEFAULT 'active',
    delivery_location TEXT,
    delivery_fee NUMERIC(12,2) NOT NULL DEFAULT 0,
    subtotal NUMERIC(12,2) NOT NULL DEFAULT 0,
    total NUMERIC(12,2) NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.cart_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    cart_id UUID NOT NULL REFERENCES public.carts(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
    variant_id UUID NOT NULL REFERENCES public.product_variants(id) ON DELETE CASCADE,
    quantity INTEGER NOT NULL,
    unit_price NUMERIC(12,2) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    order_number TEXT NOT NULL UNIQUE,
    customer_id UUID NOT NULL REFERENCES public.customers(id) ON DELETE CASCADE,
    cart_id UUID REFERENCES public.carts(id) ON DELETE SET NULL,
    status TEXT NOT NULL DEFAULT 'pending_payment',
    subtotal NUMERIC(12,2) NOT NULL,
    delivery_fee NUMERIC(12,2) NOT NULL DEFAULT 0,
    total_amount NUMERIC(12,2) NOT NULL,
    currency TEXT NOT NULL DEFAULT 'NGN',
    delivery_address TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.order_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES public.products(id),
    variant_id UUID NOT NULL REFERENCES public.product_variants(id),
    product_name TEXT NOT NULL,
    variant_name TEXT NOT NULL,
    quantity INTEGER NOT NULL,
    unit_price NUMERIC(12,2) NOT NULL,
    line_total NUMERIC(12,2) NOT NULL
);

CREATE TABLE IF NOT EXISTS public.inventory_reservations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    variant_id UUID NOT NULL REFERENCES public.product_variants(id) ON DELETE CASCADE,
    order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
    quantity INTEGER NOT NULL,
    status TEXT NOT NULL DEFAULT 'active',
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.payments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    business_id UUID NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
    order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
    provider TEXT NOT NULL DEFAULT 'mock',
    reference TEXT NOT NULL UNIQUE,
    expected_amount NUMERIC(12,2) NOT NULL,
    paid_amount NUMERIC(12,2),
    currency TEXT NOT NULL DEFAULT 'NGN',
    status TEXT NOT NULL DEFAULT 'initialized',
    checkout_url TEXT,
    verified_at TIMESTAMPTZ,
    raw_response JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 2. Helpful Indexes
-- ----------------------------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_customers_business_phone ON public.customers (business_id, phone);
CREATE INDEX IF NOT EXISTS idx_conversations_business_customer ON public.conversations (business_id, customer_id, last_message_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_conversation ON public.messages (conversation_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_products_business_active ON public.products (business_id, is_active);
CREATE INDEX IF NOT EXISTS idx_variants_product_active ON public.product_variants (product_id, is_active);
CREATE INDEX IF NOT EXISTS idx_orders_business_customer ON public.orders (business_id, customer_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_orders_status ON public.orders (business_id, status);
CREATE INDEX IF NOT EXISTS idx_reservations_expiry ON public.inventory_reservations (status, expires_at);
CREATE INDEX IF NOT EXISTS idx_payments_order ON public.payments (business_id, order_id);

-- ----------------------------------------------------------------------------
-- 3. Inventory Reservation & Commit Functions
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.reserve_variant_stock(
    p_business_id uuid,
    p_variant_id uuid,
    p_order_id uuid,
    p_qty integer,
    p_hold_minutes integer DEFAULT 30
)
RETURNS text
LANGUAGE plpgsql
AS $function$
DECLARE
    v_available INT;
BEGIN
    IF p_qty <= 0 OR p_hold_minutes <= 0 THEN
        RETURN 'invalid_input';
    END IF;

    -- Lock the order and make sure it belongs to this shop and is awaiting payment
    PERFORM 1
    FROM orders
    WHERE id = p_order_id
      AND business_id = p_business_id
      AND status = 'pending_payment'
    FOR UPDATE;

    IF NOT FOUND THEN
        RETURN 'invalid_order';
    END IF;

    -- Stop duplicate holds for the same order and size
    PERFORM 1
    FROM inventory_reservations
    WHERE order_id = p_order_id
      AND variant_id = p_variant_id
      AND business_id = p_business_id
      AND status IN ('active', 'committed');

    IF FOUND THEN
        RETURN 'already_reserved';
    END IF;

    -- Lock the size row and verify BOTH the size AND its parent product belong to this shop
    SELECT (pv.quantity - pv.reserved_quantity) INTO v_available
    FROM product_variants pv
    JOIN products p
      ON p.id = pv.product_id
     AND p.business_id = pv.business_id
    WHERE pv.id = p_variant_id
      AND pv.business_id = p_business_id
      AND pv.is_active = TRUE
      AND p.is_active = TRUE
    FOR UPDATE OF pv;

    IF NOT FOUND THEN
        RETURN 'invalid_variant';
    END IF;

    IF v_available < p_qty THEN
        RETURN 'out_of_stock';
    END IF;

    -- Lock the stock and write the temporary HOLD slip
    UPDATE product_variants
    SET reserved_quantity = reserved_quantity + p_qty,
        updated_at = NOW()
    WHERE id = p_variant_id
      AND business_id = p_business_id;

    INSERT INTO inventory_reservations (
        business_id, variant_id, order_id, quantity, status, expires_at
    )
    VALUES (
        p_business_id, p_variant_id, p_order_id, p_qty, 'active',
        NOW() + make_interval(mins => p_hold_minutes)
    );

    RETURN 'reserved';
END;
$function$;

CREATE OR REPLACE FUNCTION public.commit_order_inventory(
    p_business_id uuid,
    p_order_id uuid
)
RETURNS text
LANGUAGE plpgsql
AS $function$
DECLARE
    v_order_status TEXT;
    v_order_total NUMERIC(12,2);
    v_order_currency TEXT;
    v_payment_verified BOOLEAN;
    v_has_committed BOOLEAN;
    v_has_expired BOOLEAN;
    v_active_count INT := 0;
    rec RECORD;
BEGIN
    -- 1. Lock the order first (prevents clash with the expiry timer)
    SELECT status, total_amount, currency
    INTO v_order_status, v_order_total, v_order_currency
    FROM orders
    WHERE id = p_order_id
      AND business_id = p_business_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RETURN 'invalid_order';
    END IF;

    -- 2. Stop committing the same order twice
    SELECT EXISTS (
        SELECT 1
        FROM inventory_reservations
        WHERE order_id = p_order_id
          AND business_id = p_business_id
          AND status = 'committed'
    ) INTO v_has_committed;

    IF v_order_status IN ('paid', 'processing', 'dispatched', 'completed') OR v_has_committed THEN
        RETURN 'already_committed';
    END IF;

    -- 3. Database itself verifies a matching PAID receipt exists in payments
    SELECT EXISTS (
        SELECT 1
        FROM payments
        WHERE order_id = p_order_id
          AND business_id = p_business_id
          AND status = 'verified'
          AND paid_amount = v_order_total
          AND currency = v_order_currency
    ) INTO v_payment_verified;

    IF NOT v_payment_verified THEN
        RETURN 'payment_not_verified';
    END IF;

    -- 4. Refuse to commit if ANY hold slip already expired
    SELECT EXISTS (
        SELECT 1
        FROM inventory_reservations
        WHERE order_id = p_order_id
          AND business_id = p_business_id
          AND (status = 'expired' OR (status = 'active' AND expires_at < NOW()))
    ) INTO v_has_expired;

    IF v_has_expired THEN
        RETURN 'reservation_expired';
    END IF;

    -- 5. Subtract stock permanently for every valid hold slip
    FOR rec IN
        SELECT id, variant_id, quantity
        FROM inventory_reservations
        WHERE order_id = p_order_id
          AND business_id = p_business_id
          AND status = 'active'
          AND expires_at >= NOW()
        ORDER BY variant_id
        FOR UPDATE
    LOOP
        UPDATE product_variants
        SET quantity = quantity - rec.quantity,
            reserved_quantity = reserved_quantity - rec.quantity,
            updated_at = NOW()
        WHERE id = rec.variant_id
          AND business_id = p_business_id
          AND quantity >= rec.quantity
          AND reserved_quantity >= rec.quantity;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Stock mismatch while committing variant % for order %', rec.variant_id, p_order_id;
        END IF;

        UPDATE inventory_reservations
        SET status = 'committed'
        WHERE id = rec.id;

        v_active_count := v_active_count + 1;
    END LOOP;

    IF v_active_count = 0 THEN
        RETURN 'no_active_reservation';
    END IF;

    RETURN 'committed';
END;
$function$;

CREATE OR REPLACE FUNCTION public.release_expired_reservations()
RETURNS integer
LANGUAGE plpgsql
AS $function$
DECLARE
    rec RECORD;
    released_count INT := 0;
BEGIN
    FOR rec IN
        SELECT r.id, r.variant_id, r.business_id, r.quantity
        FROM inventory_reservations r
        JOIN orders o
          ON o.id = r.order_id
         AND o.business_id = r.business_id
        WHERE r.status = 'active'
          AND r.expires_at < NOW()
          AND o.status = 'pending_payment'
        ORDER BY r.order_id, r.variant_id
        FOR UPDATE OF o, r SKIP LOCKED
    LOOP
        UPDATE product_variants
        SET reserved_quantity = GREATEST(0, reserved_quantity - rec.quantity),
            updated_at = NOW()
        WHERE id = rec.variant_id
          AND business_id = rec.business_id;

        UPDATE inventory_reservations
        SET status = 'expired'
        WHERE id = rec.id;

        released_count := released_count + 1;
    END LOOP;

    RETURN released_count;
END;
$function$;
