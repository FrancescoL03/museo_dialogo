-- Tabella delle opere

CREATE TABLE public.opere (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    titolo TEXT NOT NULL,
    autore TEXT NOT NULL,
    anno TEXT NOT NULL DEFAULT '',
    immagine_url TEXT NOT NULL DEFAULT '',
    informazioni TEXT NOT NULL,
    descrizione TEXT NOT NULL
);

-- Tabella delle domande dei visitatori

CREATE TABLE public.domande (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    opera_id BIGINT NOT NULL
        REFERENCES public.opere(id) ON DELETE CASCADE,
    domanda TEXT NOT NULL,
    risposta TEXT NOT NULL,
    data_creazione TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Identificazione del curatore autorizzato

CREATE OR REPLACE FUNCTION public.is_curatore()
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
SET search_path = ''
AS $$
    SELECT COALESCE(
        auth.uid() = 'd6b68af2-1fc1-41ce-ae5d-074a54a7066a'::uuid,
        FALSE
    );
$$;

REVOKE ALL ON FUNCTION public.is_curatore() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_curatore() TO authenticated;

-- Attivazione Row Level Security

ALTER TABLE public.opere ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.domande ENABLE ROW LEVEL SECURITY;

-- Permessi di accesso alle tabelle

REVOKE ALL ON public.opere FROM anon, authenticated;
REVOKE ALL ON public.domande FROM anon, authenticated;

GRANT SELECT ON public.opere TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.opere TO authenticated;
GRANT SELECT ON public.domande TO authenticated;

-- Tutti possono consultare le opere

CREATE POLICY "Lettura pubblica opere"
ON public.opere
FOR SELECT
TO anon, authenticated
USING (true);

-- Solo il curatore può aggiungere opere

CREATE POLICY "Inserimento opere curatore"
ON public.opere
FOR INSERT
TO authenticated
WITH CHECK (public.is_curatore());

-- Solo il curatore può modificare opere

CREATE POLICY "Modifica opere curatore"
ON public.opere
FOR UPDATE
TO authenticated
USING (public.is_curatore())
WITH CHECK (public.is_curatore());

-- Solo il curatore può eliminare opere

CREATE POLICY "Eliminazione opere curatore"
ON public.opere
FOR DELETE
TO authenticated
USING (public.is_curatore());

-- Solo il curatore può consultare le domande

CREATE POLICY "Lettura domande curatore"
ON public.domande
FOR SELECT
TO authenticated
USING (public.is_curatore());