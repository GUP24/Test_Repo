


--exec dba.UDFStageToDbo
CREATE FUNCTION [stage].[mapMinDate] (@dtDate1 datetime, @dtDate2 datetime)  

RETURNS datetime

BEGIN 
	DECLARE @dtMinDate datetime

	SELECT @dtMinDate = 
		CASE 
			WHEN @dtDate1 IS NULL	 AND @dtDate2 IS NOT NULL 	THEN @dtDate2
			WHEN @dtDate1 IS NOT NULL 	AND @dtDate2 IS NULL 	THEN @dtDate1
			WHEN @dtDate1 IS NOT NULL 	AND @dtDate2 IS NOT NULL 	THEN 
				CASE
					WHEN @dtDate1 < @dtDate2 THEN
						@dtDate1
					ELSE @dtDate2
				END
			ELSE Null
		END

	RETURN @dtMinDate
END






go
dba.stagetodbo
go
