



--exec dba.UDFStageToDbo
CREATE FUNCTION [stage].[mapGetBusinessDaysCount] (@StartDate datetime, @EndDate datetime)  

RETURNS INT

BEGIN 
	DECLARE @nDays INT


SELECT @nDays = 	
	(
	
	SELECT    (DATEDIFF(dd, @StartDate, @EndDate) + 1)   -(DATEDIFF(wk, @StartDate, @EndDate) * 2)   -(CASE WHEN DATENAME(dw, @StartDate) = 'Sunday' THEN 1 ELSE 0 END)   -(CASE WHEN DATENAME(dw, @EndDate) = 'Saturday' THEN 1 ELSE 0 END) 

)


	RETURN @nDays
END








go
dba.stagetodbo
go
