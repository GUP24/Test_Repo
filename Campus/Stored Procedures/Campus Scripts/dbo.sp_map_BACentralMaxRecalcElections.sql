   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_map_BACentralMaxRecalcElections]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_map_BACentralMaxRecalcElections]
GO



CREATE PROCEDURE [dbo].[sp_map_BACentralMaxRecalcElections]
						(
						@dteScheduleDate				as datetime,						
						@intMaxElections				as int OUTPUT

						)


AS


/******************************************************************
Purpose :	This Proc will return the max # of elections before forcing a recalc
			on the next day.  If # is less than zero then there is no more room to
			run recalc on the day specified.
			
		

Inputs  :   ScheduleDate

Outputs :   Maximum Elections
		
Returns :   None

Authors	:	Richard W Collins		12/06/2007		ITG #

History:	
		
		
Notes:		

Sample:


DECLARE @dteScheduleDate as datetime
DECLARE @intMaxElections as int


SET @dteScheduleDate = xx


EXEC 	sp_map_BACentralMaxRecalcElections  	@dteScheduleDate,
												@intMaxElections OUTPUT

PRINT @intMaxElections
										
******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL as varchar(8000)

DECLARE @intMaxRecalcElections as int
DECLARE @intCurElections as int
DECLARE @varMaxRecalcElections as varchar(1000)
DECLARE @varScheduleDate as varchar(100)

/*

DECLARE @dteScheduleDate as datetime
DECLARE @intMaxElections as int

SET @dteScheduleDate = '12/04/2007 00:10:00'



*/


SET NOCOUNT ON

SET @varScheduleDate = Convert(varchar,@dteScheduleDate,101)

SELECT	@varMaxRecalcElections = SettingValue
FROM	MapperSettings
WHERE	SettingName = 'MCC_MaxNightlyCostRecalcElections'


IF(ISNUMERIC(@varMaxRecalcElections) = 1)
BEGIN

	SET @intMaxRecalcElections = CAST(@varMaxRecalcElections as int)
	
	SET @intCurElections = 0
	
	SELECT 	@intCurElections = SUM(TotalElections)
	FROM 	BACentralRecalc
	WHERE	ScheduleDate >= @varScheduleDate 
	AND		ScheduleDate < DATEADD(d,1,CAST(@varScheduleDate as datetime))
	
	SET @intMaxElections = @intMaxRecalcElections - ISNULL(@intCurElections,0)

END
ELSE
BEGIN

	SET @intMaxElections = 10000

END
		

SET NOCOUNT OFF





GO

