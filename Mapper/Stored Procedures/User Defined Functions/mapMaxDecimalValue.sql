CREATE FUNCTION [stage].[mapMaxDecimalValue] (@Value1 DECIMAL(12,2), @Value2 DECIMAL(12,2))  

RETURNS DECIMAL(12,2)

BEGIN 
	DECLARE @dtMaxDate DECIMAL(12,2)

	SELECT @dtMaxDate = 
		CASE 
			WHEN @Value1 IS NULL	 AND @Value2 IS NOT NULL 	THEN @Value2
			WHEN @Value1 IS NOT NULL 	AND @Value2 IS NULL 	THEN @Value1
			WHEN @Value1 IS NOT NULL 	AND @Value2 IS NOT NULL 	THEN 
				CASE
					WHEN @Value1 > @Value2 THEN
						@Value1
					ELSE @Value2
				END
			ELSE Null
		END

	RETURN @dtMaxDate
END






go
dba.stagetodbo
go
