
--exec dba.UDFStageToDbo
CREATE FUNCTION [stage].[mapMinDecimalValue] (@dtValue1 decimal(12,2), @dtValue2 decimal (12,2))


RETURNS datetime

BEGIN 
	DECLARE @dtMinValue decimal(12,2)

	SELECT @dtMinValue = 
		CASE 
			WHEN @dtValue1 IS NULL	 AND @dtValue2 IS NOT NULL 	THEN @dtValue2
			WHEN @dtValue1 IS NOT NULL 	AND @dtValue2 IS NULL 	THEN @dtValue1
			WHEN @dtValue1 IS NOT NULL 	AND @dtValue2 IS NOT NULL 	THEN 
				CASE
					WHEN @dtValue1 < @dtValue2 THEN
						@dtValue1
					ELSE @dtValue2
				END
			ELSE Null
		END

	RETURN @dtMinValue
END





go
dba.stagetodbo
go
