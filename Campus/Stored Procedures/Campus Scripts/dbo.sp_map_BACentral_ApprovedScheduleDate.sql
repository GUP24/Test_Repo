   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_map_BACentral_ApprovedScheduleDate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_map_BACentral_ApprovedScheduleDate]
GO



CREATE PROCEDURE [dbo].[sp_map_BACentral_ApprovedScheduleDate]
						(
						@dteScheduleDate				as datetime,						
						@dteApprovedDate				as datetime OUTPUT

						)


AS


/******************************************************************
Purpose :	This Proc will return next available approved date to run
			a recalc on BACentral
			
		

Inputs  :   (none)

Outputs :   Maximum Elections
		
Returns :   None

Authors	:	Richard W Collins		12/07/2007		ITG #

History:	
		
		
Notes:		

Sample:


DECLARE @dteScheduleDate as datetime
DECLARE @dteApprovedDate as datetime


SET @dteScheduleDate = '12/04/2007 00:10:00'


EXEC 	sp_map_BACentral_ApprovedScheduleDate  	@dteScheduleDate,
												@dteApprovedDate OUTPUT

PRINT @dteApprovedDate
										
******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @varSQL as varchar(8000)

DECLARE @intMaxRecalcElections as int
DECLARE @intCurElections as int
DECLARE @varMaxRecalcElections as varchar(1000)

DECLARE @bitDate as bit


/*

DECLARE @dteScheduleDate as datetime
DECLARE @dteApprovedDate as datetime


SET @dteScheduleDate = '12/04/2007 00:10:00'



*/


SET NOCOUNT ON

SET @intCurElections = 0
SET @dteApprovedDate = @dteScheduleDate 
SET @bitDate = 0

WHILE(@bitDate = 0)
BEGIN

	EXEC sp_map_BACentralMaxRecalcElections @dteApprovedDate, @intCurElections OUTPUT
	
	IF(@intCurElections < 0)
	BEGIN
	
		SET @dteApprovedDate = DATEADD(d,1,@dteApprovedDate)
		
		SET @intCurElections = 0
	END
	ELSE
	BEGIN
		SET @bitDate = 1
	END

END

		

SET NOCOUNT OFF





GO

