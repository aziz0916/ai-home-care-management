BEGIN;

CREATE OR REPLACE FUNCTION public.increment_service_record_content_version()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
  IF ROW(
    NEW."clientId",
    NEW.service_date,
    NEW.service_type,
    NEW.service_minutes,
    NEW.notes,
    NEW.fall,
    NEW.abnormal_description
  ) IS DISTINCT FROM ROW(
    OLD."clientId",
    OLD.service_date,
    OLD.service_type,
    OLD.service_minutes,
    OLD.notes,
    OLD.fall,
    OLD.abnormal_description
  ) THEN
    NEW.content_version := COALESCE(OLD.content_version, 0) + 1;
    NEW.ai_review_status := 'pending';
    NEW.ai_summary_status := 'pending';
    NEW.ai_review_comment := NULL;
  END IF;

  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS service_records_content_version_trigger
  ON public.service_records;

CREATE TRIGGER service_records_content_version_trigger
BEFORE UPDATE ON public.service_records
FOR EACH ROW
EXECUTE FUNCTION public.increment_service_record_content_version();

COMMIT;
