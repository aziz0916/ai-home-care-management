BEGIN;

CREATE FUNCTION public.set_abnormal_handling_status()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
DECLARE
  new_is_abnormal boolean;
  old_is_abnormal boolean;
BEGIN
  new_is_abnormal :=
    NEW.fall IS TRUE
    OR NULLIF(BTRIM(NEW.abnormal_description), '') IS NOT NULL;

  IF TG_OP = 'INSERT' THEN
    IF new_is_abnormal AND NEW.abnormal_handling_status IS NULL THEN
      NEW.abnormal_handling_status := 'pending';
    END IF;

  ELSIF ROW(NEW.fall, NEW.abnormal_description)
        IS DISTINCT FROM
        ROW(OLD.fall, OLD.abnormal_description)
        AND new_is_abnormal THEN

    old_is_abnormal :=
      OLD.fall IS TRUE
      OR NULLIF(BTRIM(OLD.abnormal_description), '') IS NOT NULL;

    IF OLD.abnormal_handling_status IS NULL
       OR OLD.abnormal_handling_status = 'closed' THEN
      NEW.abnormal_handling_status := 'pending';
    END IF;
  END IF;

  RETURN NEW;
END;
$function$;

CREATE TRIGGER service_records_abnormal_handling_trigger
BEFORE INSERT OR UPDATE ON public.service_records
FOR EACH ROW
EXECUTE FUNCTION public.set_abnormal_handling_status();

COMMIT;


