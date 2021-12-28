/******************************************************************************************
PROCEDURE NAME:	stp_S_RemainingChecksByYear
AUTHOR:		Carlis Knight
DATE CREATED:	3/5/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_RemainingChecksByYear
	@PayCycleID int,
	@EffectiveDate smalldatetime,
	@CalendarYear int

AS

SET NOCOUNT ON


SELECT	count(*) AS PayCheckCount
FROM	PayCalendar
WHERE	PayCycleID = @PayCycleID
		AND PayrollSnapDate >= @EffectiveDate 
		AND datepart(yyyy,PayrollSnapDate) = @CalendarYear