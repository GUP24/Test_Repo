/******************************************************************************************
PROCEDURE NAME:	stp_S_NextYearRemainingChecksByYear
AUTHOR:		Carlis Knight
DATE CREATED:	3/9/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_NextYearRemainingChecksByYear
	@PayCycleID int,
	@EffectiveDate smalldatetime,
	@CalendarYear int

AS

SET NOCOUNT ON


SELECT	count(*) AS PayCheckCount
FROM	NextYearPayCalendar
WHERE	PayCycleID = @PayCycleID
		AND PayrollSnapDate >= @EffectiveDate 
		AND datepart(yyyy,PayrollSnapDate) = @CalendarYear