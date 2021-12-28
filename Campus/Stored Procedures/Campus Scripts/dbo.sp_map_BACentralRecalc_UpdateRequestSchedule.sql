   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_map_BACentralRecalc_UpdateRequestSchedule]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_map_BACentralRecalc_UpdateRequestSchedule]
GO



CREATE PROCEDURE [dbo].[sp_map_BACentralRecalc_UpdateRequestSchedule]
						(
						@intmccLoginID				as int,
						@intRecalcID				as int,
						@dteScheduleDate			as datetime

						)


AS


/******************************************************************
Purpose :	This Proc will update the ScheduleDate to a BACentralRecalc 
			request for recalculation
			
		

Inputs  :   mccLoginID,
			RecalcID
			ScheduleDate
		
Returns :   None

Authors	:	Richard W Collins		12/06/2007		ITG #

History:	
		
		
Notes:		

Sample:


DECLARE @intmccLoginID as int
DECLARE @intRecalcID as int
DECLARE @dteScheduleDate as datetime

SET @intmccLoginID = xx
SET @intRecalcID = xx
SET @dteScheduleDate = getdate()

EXEC 	sp_map_BACentralRecalc_UpdateRequestSchedule  	@intmccLoginID,
														@intRecalcID,
														@dteScheduleDate
										
******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL as varchar(8000)
/*

DECLARE @intmccLoginID as int
DECLARE @intRecalcID as int
DECLARE @dteScheduleDate as datetime

SET @intmccLoginID = xx
SET @intRecalcID = xx
SET @dteScheduleDate = getdate()


*/


SET NOCOUNT ON


UPDATE 	B
SET		ScheduleDate = @dteScheduleDate,
		mccLoginID = @intmccLoginID
FROM	BACentralRecalc B
WHERE	B.[BACentralRecalcID] = @intRecalcID
	
	
		

SET NOCOUNT OFF





GO

