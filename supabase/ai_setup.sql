-- Tabella tecnica per monitorare le richieste AI

CREATE TABLE public.ai_utilizzo (
    utente_id UUID NOT NULL,
    giorno DATE NOT NULL,
    richieste INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (utente_id, giorno)
);

ALTER TABLE public.ai_utilizzo ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.ai_utilizzo FROM anon, authenticated;

GRANT SELECT, INSERT, UPDATE
ON public.ai_utilizzo TO service_role;


-- Funzione per controllare i limiti giornalieri

CREATE OR REPLACE FUNCTION public.registra_richiesta_ai(
    p_utente UUID
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
    oggi DATE := (now() AT TIME ZONE 'UTC')::date;
    totale BIGINT;
    personali INTEGER;
BEGIN
    PERFORM pg_advisory_xact_lock(20261209);

    SELECT COALESCE(SUM(richieste), 0)
    INTO totale
    FROM public.ai_utilizzo
    WHERE giorno = oggi;

    SELECT richieste
    INTO personali
    FROM public.ai_utilizzo
    WHERE utente_id = p_utente
      AND giorno = oggi;

    IF totale >= 40 OR COALESCE(personali, 0) >= 20 THEN
        RETURN FALSE;
    END IF;

    INSERT INTO public.ai_utilizzo
        (utente_id, giorno, richieste)
    VALUES
        (p_utente, oggi, 1)
    ON CONFLICT (utente_id, giorno)
    DO UPDATE SET richieste = ai_utilizzo.richieste + 1;

    RETURN TRUE;
END;
$$;


-- Soltanto il server può registrare le richieste

REVOKE ALL ON FUNCTION public.registra_richiesta_ai(UUID)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.registra_richiesta_ai(UUID)
TO service_role;


-- Il server può salvare le domande dei visitatori

GRANT INSERT ON public.domande TO service_role;