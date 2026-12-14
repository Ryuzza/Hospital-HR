-- =====================================================================
-- Helper_ShiftMinutes.sql  -  Hospital HR, Stage D
-- Helper function (used by the trigger trg_employee_shift_check).
--
-- fn_shift_minutes(start_time, end_time) -> the length of a shift in
-- minutes. Shift times are stored as text 'HH:MM'. A shift whose end is
-- before its start crosses midnight (e.g. 22:00-06:00 = 480 minutes).
-- =====================================================================

CREATE OR REPLACE FUNCTION fn_shift_minutes(p_start VARCHAR, p_end VARCHAR)
RETURNS INT
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_start INT;
    v_end   INT;
BEGIN
    -- 'HH:MM' -> minutes from midnight
    v_start := split_part(p_start, ':', 1)::INT * 60 + split_part(p_start, ':', 2)::INT;
    v_end   := split_part(p_end,   ':', 1)::INT * 60 + split_part(p_end,   ':', 2)::INT;

    IF v_end > v_start THEN
        RETURN v_end - v_start;              -- same day
    ELSE
        RETURN v_end + 24 * 60 - v_start;    -- crosses midnight
    END IF;

EXCEPTION
    WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'Invalid shift time "%"-"%": expected HH:MM', p_start, p_end
              USING ERRCODE = 'invalid_parameter_value';
END;
$$;

-- Check
SELECT fn_shift_minutes('08:00', '16:00') AS day_shift,
       fn_shift_minutes('22:30', '06:30') AS night_shift;
