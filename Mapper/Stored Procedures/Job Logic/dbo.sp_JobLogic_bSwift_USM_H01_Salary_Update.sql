CREATE PROCEDURE stage.sp_JobLogic_bSwift_USM_H01_Salary_Update
	(  
		@intClientID  		as int,   
		@intJobID    		as int,  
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

Authors	:	Bobby Viall			08/25/2011

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_bSwift_USM_H01_Salary_Update'


SELECT	@intTestMode		= TestMode,
		@intAuditMode  		= AuditMode,  
		@intTrackChanges	= OutboundChangesOnly
FROM	mapJobsPrefs
WHERE	mapJobsID			= @intJobID
	

SET @varLogMsg = 'Add leading zeroes to SSN'

UPDATE	DataIOGeneric
SET		Field5		= CASE LEN(Field5)
						WHEN 6 THEN '000' + Field5
						WHEN 7 THEN '00' + Field5
						WHEN 8 THEN '0' + Field5
						END
WHERE	mapJobID	= @intJobID
	AND	LEN(Field5) < 9

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
	

SET @varLogMsg = 'Compare salaries'

UPDATE	GN
SET		mapErrorCode			= 22
FROM	DataIOGeneric GN
INNER JOIN DataIOMember ME
	ON	ME.mapJobID				= GN.mapJobID
	AND	REPLACE(ME.SSN,'-','')	= GN.Field5
	AND	ME.mapDirectionFlag		= GN.mapDirectionFlag
	AND	ME.RelationCode			= '1'
INNER JOIN DataIOSalary	SA
	ON	ME.mapJobID				= SA.mapJobID
	AND	ME.MemberID				= SA.MemberID
	AND	ME.mapDirectionFlag		= SA.mapDirectionFlag
	AND	ME.RelationCode			= '1'
	AND SA.SalaryName			= 'AnnualSalary'
WHERE	GN.mapJobID				= @intJobID
	AND	GN.mapErrorCode			IS NULL
	AND	GN.Field13				= SA.SalaryValue

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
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
