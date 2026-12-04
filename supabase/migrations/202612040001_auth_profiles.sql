-- CIVIC SENSE authentication foundation.
-- Apply to the Supabase project's PostgreSQL database.
-- Email is verified by Supabase Auth. Mobile number is profile data only;
-- no SMS OTP or phone verification is used.

CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT NOT NULL UNIQUE,
    full_name TEXT NOT NULL CHECK (length(trim(full_name)) BETWEEN 1 AND 120),
    mobile_number TEXT NOT NULL
        CHECK (mobile_number ~ '^\+[1-9][0-9]{7,14}$'),
    avatar_key TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.user_roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL UNIQUE REFERENCES public.profiles(id) ON DELETE CASCADE,
    role TEXT NOT NULL DEFAULT 'citizen'
        CHECK (role IN ('citizen', 'department_staff', 'super_admin')),
    granted_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE OR REPLACE FUNCTION public.civic_sense_handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
    supplied_name TEXT;
    supplied_mobile TEXT;
BEGIN
    -- Supabase creates an unconfirmed auth.users row when it sends the
    -- registration OTP. Do not create an application profile until the
    -- email has actually been verified.
    IF NEW.email_confirmed_at IS NULL THEN
        RETURN NEW;
    END IF;

    supplied_name := NULLIF(trim(NEW.raw_user_meta_data ->> 'full_name'), '');
    supplied_mobile := NEW.raw_user_meta_data ->> 'mobile_number';

    IF supplied_name IS NULL OR supplied_mobile IS NULL
       OR supplied_mobile !~ '^\\+[1-9][0-9]{7,14}

    INSERT INTO public.profiles (id, email, full_name, mobile_number)
    VALUES (NEW.id, lower(NEW.email), supplied_name, supplied_mobile)
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.user_roles (user_id, role)
    VALUES (NEW.id, 'citizen')
    ON CONFLICT (user_id) DO NOTHING;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_user_created ON auth.users;
CREATE TRIGGER civic_sense_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_handle_new_user();

DROP TRIGGER IF EXISTS civic_sense_auth_user_verified ON auth.users;
CREATE TRIGGER civic_sense_auth_user_verified
AFTER UPDATE OF email_confirmed_at ON auth.users
FOR EACH ROW
WHEN (OLD.email_confirmed_at IS DISTINCT FROM NEW.email_confirmed_at)
EXECUTE FUNCTION public.civic_sense_handle_new_user();

CREATE OR REPLACE FUNCTION public.civic_sense_sync_auth_email()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF NEW.email IS DISTINCT FROM OLD.email THEN
        UPDATE public.profiles
        SET email = lower(NEW.email),
            updated_at = now()
        WHERE id = NEW.id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_email_updated ON auth.users;
CREATE TRIGGER civic_sense_auth_email_updated
AFTER UPDATE OF email ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_sync_auth_email();

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profiles_select_own ON public.profiles;
CREATE POLICY profiles_select_own
ON public.profiles FOR SELECT
TO authenticated
USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS profiles_update_own ON public.profiles;
CREATE POLICY profiles_update_own
ON public.profiles FOR UPDATE
TO authenticated
USING (id = (SELECT auth.uid()))
WITH CHECK (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS user_roles_select_own ON public.user_roles;
CREATE POLICY roles_select_own
ON public.user_roles FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON public.profiles FROM anon, authenticated;
REVOKE ALL ON public.user_roles FROM anon, authenticated;
GRANT SELECT ON public.profiles, public.user_roles TO authenticated;
GRANT UPDATE (full_name, mobile_number, avatar_key)
ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.civic_sense_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_profiles_updated_at ON public.profiles;
CREATE TRIGGER civic_sense_profiles_updated_at
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_set_updated_at();

-- No client INSERT/DELETE/UPDATE policy exists for user_roles.
-- Only trusted server-side provisioning may grant staff or super-admin roles.
 THEN
        RAISE EXCEPTION 'CIVIC SENSE registration requires a full name and valid mobile number';
    END IF;

    INSERT INTO public.profiles (id, email, full_name, mobile_number)
    VALUES (NEW.id, lower(NEW.email), supplied_name, supplied_mobile)
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.user_roles (user_id, role)
    VALUES (NEW.id, 'citizen')
    ON CONFLICT (user_id) DO NOTHING;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_user_created ON auth.users;
CREATE TRIGGER civic_sense_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_handle_new_user();

CREATE OR REPLACE FUNCTION public.civic_sense_sync_auth_email()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF NEW.email IS DISTINCT FROM OLD.email THEN
        UPDATE public.profiles
        SET email = lower(NEW.email),
            updated_at = now()
        WHERE id = NEW.id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_email_updated ON auth.users;
CREATE TRIGGER civic_sense_auth_email_updated
AFTER UPDATE OF email ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_sync_auth_email();

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profiles_select_own ON public.profiles;
CREATE POLICY profiles_select_own
ON public.profiles FOR SELECT
TO authenticated
USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS profiles_update_own ON public.profiles;
CREATE POLICY profiles_update_own
ON public.profiles FOR UPDATE
TO authenticated
USING (id = (SELECT auth.uid()))
WITH CHECK (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS roles_select_own ON public.user_roles;
CREATE POLICY roles_select_own
ON public.user_roles FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON public.profiles FROM anon, authenticated;
REVOKE ALL ON public.user_roles FROM anon, authenticated;
GRANT SELECT ON public.profiles, public.user_roles TO authenticated;
GRANT UPDATE (full_name, mobile_number, avatar_key)
ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.civic_sense_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_profiles_updated_at ON public.profiles;
CREATE TRIGGER civic_sense_profiles_updated_at
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_set_updated_at();

-- No client INSERT/DELETE/UPDATE policy exists for user_roles.
-- Only trusted server-side provisioning may grant staff or super-admin roles.
 THEN
        RAISE EXCEPTION 'CIVIC SENSE registration requires a full name and valid mobile number';
    END IF;

    INSERT INTO public.profiles (id, email, full_name, mobile_number)
    VALUES (NEW.id, lower(NEW.email), supplied_name, supplied_mobile)
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.user_roles (user_id, role)
    VALUES (NEW.id, 'citizen')
    ON CONFLICT (user_id) DO NOTHING;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_user_created ON auth.users;
CREATE TRIGGER civic_sense_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_handle_new_user();

DROP TRIGGER IF EXISTS civic_sense_auth_user_verified ON auth.users;
CREATE TRIGGER civic_sense_auth_user_verified
AFTER UPDATE OF email_confirmed_at ON auth.users
FOR EACH ROW
WHEN (OLD.email_confirmed_at IS DISTINCT FROM NEW.email_confirmed_at)
EXECUTE FUNCTION public.civic_sense_handle_new_user();

CREATE OR REPLACE FUNCTION public.civic_sense_sync_auth_email()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF NEW.email IS DISTINCT FROM OLD.email THEN
        UPDATE public.profiles
        SET email = lower(NEW.email),
            updated_at = now()
        WHERE id = NEW.id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_email_updated ON auth.users;
CREATE TRIGGER civic_sense_auth_email_updated
AFTER UPDATE OF email ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_sync_auth_email();

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profiles_select_own ON public.profiles;
CREATE POLICY profiles_select_own
ON public.profiles FOR SELECT
TO authenticated
USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS profiles_update_own ON public.profiles;
CREATE POLICY profiles_update_own
ON public.profiles FOR UPDATE
TO authenticated
USING (id = (SELECT auth.uid()))
WITH CHECK (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS roles_select_own ON public.user_roles;
CREATE POLICY roles_select_own
ON public.user_roles FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON public.profiles FROM anon, authenticated;
REVOKE ALL ON public.user_roles FROM anon, authenticated;
GRANT SELECT ON public.profiles, public.user_roles TO authenticated;
GRANT UPDATE (full_name, mobile_number, avatar_key)
ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.civic_sense_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_profiles_updated_at ON public.profiles;
CREATE TRIGGER civic_sense_profiles_updated_at
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_set_updated_at();

-- No client INSERT/DELETE/UPDATE policy exists for user_roles.
-- Only trusted server-side provisioning may grant staff or super-admin roles.
 THEN
        RAISE EXCEPTION 'CIVIC SENSE registration requires a full name and valid mobile number';
    END IF;

    INSERT INTO public.profiles (id, email, full_name, mobile_number)
    VALUES (NEW.id, lower(NEW.email), supplied_name, supplied_mobile)
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.user_roles (user_id, role)
    VALUES (NEW.id, 'citizen')
    ON CONFLICT (user_id) DO NOTHING;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_user_created ON auth.users;
CREATE TRIGGER civic_sense_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_handle_new_user();

CREATE OR REPLACE FUNCTION public.civic_sense_sync_auth_email()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF NEW.email IS DISTINCT FROM OLD.email THEN
        UPDATE public.profiles
        SET email = lower(NEW.email),
            updated_at = now()
        WHERE id = NEW.id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_email_updated ON auth.users;
CREATE TRIGGER civic_sense_auth_email_updated
AFTER UPDATE OF email ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_sync_auth_email();

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profiles_select_own ON public.profiles;
CREATE POLICY profiles_select_own
ON public.profiles FOR SELECT
TO authenticated
USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS profiles_update_own ON public.profiles;
CREATE POLICY profiles_update_own
ON public.profiles FOR UPDATE
TO authenticated
USING (id = (SELECT auth.uid()))
WITH CHECK (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS roles_select_own ON public.user_roles;
CREATE POLICY roles_select_own
ON public.user_roles FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON public.profiles FROM anon, authenticated;
REVOKE ALL ON public.user_roles FROM anon, authenticated;
GRANT SELECT ON public.profiles, public.user_roles TO authenticated;
GRANT UPDATE (full_name, mobile_number, avatar_key)
ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.civic_sense_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_profiles_updated_at ON public.profiles;
CREATE TRIGGER civic_sense_profiles_updated_at
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_set_updated_at();

-- No client INSERT/DELETE/UPDATE policy exists for user_roles.
-- Only trusted server-side provisioning may grant staff or super-admin roles.
 THEN
        -- OAuth providers do not supply a mobile number. Leave profile
        -- provisioning to the authenticated /me/sync completion endpoint.
        RETURN NEW;
    END IF;

    INSERT INTO public.profiles (id, email, full_name, mobile_number)
    VALUES (NEW.id, lower(NEW.email), supplied_name, supplied_mobile)
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.user_roles (user_id, role)
    VALUES (NEW.id, 'citizen')
    ON CONFLICT (user_id) DO NOTHING;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_user_created ON auth.users;
CREATE TRIGGER civic_sense_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_handle_new_user();

DROP TRIGGER IF EXISTS civic_sense_auth_user_verified ON auth.users;
CREATE TRIGGER civic_sense_auth_user_verified
AFTER UPDATE OF email_confirmed_at ON auth.users
FOR EACH ROW
WHEN (OLD.email_confirmed_at IS DISTINCT FROM NEW.email_confirmed_at)
EXECUTE FUNCTION public.civic_sense_handle_new_user();

CREATE OR REPLACE FUNCTION public.civic_sense_sync_auth_email()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF NEW.email IS DISTINCT FROM OLD.email THEN
        UPDATE public.profiles
        SET email = lower(NEW.email),
            updated_at = now()
        WHERE id = NEW.id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_email_updated ON auth.users;
CREATE TRIGGER civic_sense_auth_email_updated
AFTER UPDATE OF email ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_sync_auth_email();

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profiles_select_own ON public.profiles;
CREATE POLICY profiles_select_own
ON public.profiles FOR SELECT
TO authenticated
USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS profiles_update_own ON public.profiles;
CREATE POLICY profiles_update_own
ON public.profiles FOR UPDATE
TO authenticated
USING (id = (SELECT auth.uid()))
WITH CHECK (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS roles_select_own ON public.user_roles;
CREATE POLICY roles_select_own
ON public.user_roles FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON public.profiles FROM anon, authenticated;
REVOKE ALL ON public.user_roles FROM anon, authenticated;
GRANT SELECT ON public.profiles, public.user_roles TO authenticated;
GRANT UPDATE (full_name, mobile_number, avatar_key)
ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.civic_sense_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_profiles_updated_at ON public.profiles;
CREATE TRIGGER civic_sense_profiles_updated_at
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_set_updated_at();

-- No client INSERT/DELETE/UPDATE policy exists for user_roles.
-- Only trusted server-side provisioning may grant staff or super-admin roles.
 THEN
        RAISE EXCEPTION 'CIVIC SENSE registration requires a full name and valid mobile number';
    END IF;

    INSERT INTO public.profiles (id, email, full_name, mobile_number)
    VALUES (NEW.id, lower(NEW.email), supplied_name, supplied_mobile)
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.user_roles (user_id, role)
    VALUES (NEW.id, 'citizen')
    ON CONFLICT (user_id) DO NOTHING;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_user_created ON auth.users;
CREATE TRIGGER civic_sense_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_handle_new_user();

CREATE OR REPLACE FUNCTION public.civic_sense_sync_auth_email()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF NEW.email IS DISTINCT FROM OLD.email THEN
        UPDATE public.profiles
        SET email = lower(NEW.email),
            updated_at = now()
        WHERE id = NEW.id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_email_updated ON auth.users;
CREATE TRIGGER civic_sense_auth_email_updated
AFTER UPDATE OF email ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_sync_auth_email();

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profiles_select_own ON public.profiles;
CREATE POLICY profiles_select_own
ON public.profiles FOR SELECT
TO authenticated
USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS profiles_update_own ON public.profiles;
CREATE POLICY profiles_update_own
ON public.profiles FOR UPDATE
TO authenticated
USING (id = (SELECT auth.uid()))
WITH CHECK (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS roles_select_own ON public.user_roles;
CREATE POLICY roles_select_own
ON public.user_roles FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON public.profiles FROM anon, authenticated;
REVOKE ALL ON public.user_roles FROM anon, authenticated;
GRANT SELECT ON public.profiles, public.user_roles TO authenticated;
GRANT UPDATE (full_name, mobile_number, avatar_key)
ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.civic_sense_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_profiles_updated_at ON public.profiles;
CREATE TRIGGER civic_sense_profiles_updated_at
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_set_updated_at();

-- No client INSERT/DELETE/UPDATE policy exists for user_roles.
-- Only trusted server-side provisioning may grant staff or super-admin roles.
 THEN
        RAISE EXCEPTION 'CIVIC SENSE registration requires a full name and valid mobile number';
    END IF;

    INSERT INTO public.profiles (id, email, full_name, mobile_number)
    VALUES (NEW.id, lower(NEW.email), supplied_name, supplied_mobile)
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.user_roles (user_id, role)
    VALUES (NEW.id, 'citizen')
    ON CONFLICT (user_id) DO NOTHING;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_user_created ON auth.users;
CREATE TRIGGER civic_sense_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_handle_new_user();

DROP TRIGGER IF EXISTS civic_sense_auth_user_verified ON auth.users;
CREATE TRIGGER civic_sense_auth_user_verified
AFTER UPDATE OF email_confirmed_at ON auth.users
FOR EACH ROW
WHEN (OLD.email_confirmed_at IS DISTINCT FROM NEW.email_confirmed_at)
EXECUTE FUNCTION public.civic_sense_handle_new_user();

CREATE OR REPLACE FUNCTION public.civic_sense_sync_auth_email()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF NEW.email IS DISTINCT FROM OLD.email THEN
        UPDATE public.profiles
        SET email = lower(NEW.email),
            updated_at = now()
        WHERE id = NEW.id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_email_updated ON auth.users;
CREATE TRIGGER civic_sense_auth_email_updated
AFTER UPDATE OF email ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_sync_auth_email();

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profiles_select_own ON public.profiles;
CREATE POLICY profiles_select_own
ON public.profiles FOR SELECT
TO authenticated
USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS profiles_update_own ON public.profiles;
CREATE POLICY profiles_update_own
ON public.profiles FOR UPDATE
TO authenticated
USING (id = (SELECT auth.uid()))
WITH CHECK (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS roles_select_own ON public.user_roles;
CREATE POLICY roles_select_own
ON public.user_roles FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON public.profiles FROM anon, authenticated;
REVOKE ALL ON public.user_roles FROM anon, authenticated;
GRANT SELECT ON public.profiles, public.user_roles TO authenticated;
GRANT UPDATE (full_name, mobile_number, avatar_key)
ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.civic_sense_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_profiles_updated_at ON public.profiles;
CREATE TRIGGER civic_sense_profiles_updated_at
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_set_updated_at();

-- No client INSERT/DELETE/UPDATE policy exists for user_roles.
-- Only trusted server-side provisioning may grant staff or super-admin roles.
 THEN
        RAISE EXCEPTION 'CIVIC SENSE registration requires a full name and valid mobile number';
    END IF;

    INSERT INTO public.profiles (id, email, full_name, mobile_number)
    VALUES (NEW.id, lower(NEW.email), supplied_name, supplied_mobile)
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.user_roles (user_id, role)
    VALUES (NEW.id, 'citizen')
    ON CONFLICT (user_id) DO NOTHING;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_user_created ON auth.users;
CREATE TRIGGER civic_sense_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_handle_new_user();

CREATE OR REPLACE FUNCTION public.civic_sense_sync_auth_email()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
    IF NEW.email IS DISTINCT FROM OLD.email THEN
        UPDATE public.profiles
        SET email = lower(NEW.email),
            updated_at = now()
        WHERE id = NEW.id;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_auth_email_updated ON auth.users;
CREATE TRIGGER civic_sense_auth_email_updated
AFTER UPDATE OF email ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_sync_auth_email();

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profiles_select_own ON public.profiles;
CREATE POLICY profiles_select_own
ON public.profiles FOR SELECT
TO authenticated
USING (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS profiles_update_own ON public.profiles;
CREATE POLICY profiles_update_own
ON public.profiles FOR UPDATE
TO authenticated
USING (id = (SELECT auth.uid()))
WITH CHECK (id = (SELECT auth.uid()));

DROP POLICY IF EXISTS roles_select_own ON public.user_roles;
CREATE POLICY roles_select_own
ON public.user_roles FOR SELECT
TO authenticated
USING (user_id = (SELECT auth.uid()));

REVOKE ALL ON public.profiles FROM anon, authenticated;
REVOKE ALL ON public.user_roles FROM anon, authenticated;
GRANT SELECT ON public.profiles, public.user_roles TO authenticated;
GRANT UPDATE (full_name, mobile_number, avatar_key)
ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.civic_sense_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS civic_sense_profiles_updated_at ON public.profiles;
CREATE TRIGGER civic_sense_profiles_updated_at
BEFORE UPDATE ON public.profiles
FOR EACH ROW
EXECUTE FUNCTION public.civic_sense_set_updated_at();

-- No client INSERT/DELETE/UPDATE policy exists for user_roles.
-- Only trusted server-side provisioning may grant staff or super-admin roles.
