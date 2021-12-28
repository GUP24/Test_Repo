CREATE PROCEDURE stage.sp_JobLogic_bSwift_Praxis_E01_Unum_eEnroll2
	(  
		@intClientID  		as int,   
		@intJobID    		as int,
		@intSystemID		as int, 
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This proc will map BAFF EM data to the bSwift import spec 

Inputs  :   ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			08/24/2011

History	:	Richard W Collins		09/09/2011
		Added logic for Hourly Salary 

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_bSwift_Praxis_E01_Unum_eEnroll2'


-- If ME.Location.LocationCode changes then populate with Old ME.Location.LocationCode.  Otherwise leave blank.  Would have to pull old Location Code from archive when changing to new

UPDATE	de
SET		PriDiv			= ade.Division
FROM	DataIOeEnroll de
INNER JOIN ArchiveDataIOeEnroll ade
	ON	de.mapJobID		= ade.mapJobID
	AND	de.MemberID		= ade.MemberID
WHERE	de.mapJobID		= @intJobID
	AND	de.Division		!= ade.Division

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update Salary for Hourly employees

SET @varLogMsg = 'Update Salary for Hourly employees'

UPDATE de
SET Salary = '$' + CONVERT(varchar, CONVERT(money, SA.SalaryValue), 1)
FROM DataIOeEnroll de
INNER JOIN DataIOMember me  
	on  me.[ssn] = de.[eeMemberID] 
	and me.[mapjobid] = de.[mapjobid]
	and me.[classcode] = '83280'
	and de.[SalaryMode] = 'H'
INNER JOIN DataIOSalary SA
	ON	ME.MemberID			= SA.MemberID
	AND	ME.mapJobID			= SA.mapJobID
	AND	SA.SalaryName		= 'hourlyRate'
	AND SA.[SalaryValue] is not null
WHERE	ME.[mapjobid] = @intJobID
  
IF @@ERROR != 0   
 BEGIN  
  SET  @intError = 10  
  GOTO  ERRORHANDLER  
 END  
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


RETURN



ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
