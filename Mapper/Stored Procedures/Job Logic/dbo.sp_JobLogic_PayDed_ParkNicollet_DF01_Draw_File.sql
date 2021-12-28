CREATE PROCEDURE stage.sp_JobLogic_PayDed_ParkNicollet_DF01_Draw_File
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
Purpose :	This proc will map extracted data for PayDed 

Inputs  :   ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			03/14/2012

History	:	Bobby Viall			10/18/2012
				- Updated field names to reflect movement of fields to account for empty fields
					- Field4 is now Field7
					- Field5 is now Field12
					- Field6 is now Field13
					- Field7 is now Field19
					- Field8 is now Field20

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_PayDed_ParkNicollet_DF01_Draw_File'


-- Update Field13 (EmployeeDrawAmount) to combine EE & SP amounts
SET	@varLogMsg	= 'Update Field13 (EmployeeDrawAmount)'

UPDATE	EE
SET		EE.Field13		= CAST(EE.Field13 AS int) + CAST(SP.Field13 AS int)
FROM	DataIOGenericPayDed EE
INNER JOIN DataIOGenericPayDed SP
	ON	EE.mapJobID		= SP.mapJobID
	AND	EE.Field3		= SP.Field3
	AND	EE.KeyField3	= '1'
	AND	SP.KeyField3	= '2'
WHERE	EE.mapJobID		= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Add Decimal to Field13
SET	@varLogMsg	= 'Add Decimal to Field6'

UPDATE	DataIOGenericPayDed
SET		Field13		= CAST(Field13 AS money) / 100
FROM	DataIOGenericPayDed
WHERE	mapJobID	= @intJobID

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
