create procedure stage.sp_CustomTrackChange_PayDed_ParkNicollet_DF01_Draw_File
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
Purpose :	This proc will map extracted data for PayDed 

Inputs  :   ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			10/02/2012

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_CustomTrackChange_PayDed_ParkNicollet_DF01_Draw_File'


-- Send Terms Once
SET	@varLogMsg	= 'Error #99 - Send Terms Once'

UPDATE	DO
SET		mapErrorCode			= '99'
FROM	DataIOGenericPayDed DO
INNER JOIN ArchiveDataIOGenericPayDed ADO
	ON 	DO.mapJobID 			= ADO.mapJobID
	AND	DO.KeyField2			= ADO.KeyField2				-- InsuredSSN
	AND	DO.KeyField3			= ADO.KeyField3				-- EmployeeRecordIndicator
	AND DO.mapDirectionFlag 	= ADO.mapDirectionFlag
	AND DO.mapActionCode		= ADO.mapActionCode
	AND DO.mapActionCode		= 'T'
WHERE	DO.mapJobID				= @intJobID
	AND	DO.mapErrorCode			IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update PayrollRecordType to reflect mapActionCode
SET	@varLogMsg	= 'Update PayrollRecordType to Reflect mapActionCode'

UPDATE	DataIOGenericPayDed  
SET		Field1			= CASE	mapActionCode
								WHEN 'N' THEN 'A'
								ELSE 'C'
							END
WHERE	mapJobID		= @intJobID  
	AND	mapErrorCode	IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update Field13 (EmployeeDrawAmount) to subtract termed SP amounts
SET	@varLogMsg	= 'Update Field13 (EmployeeDrawAmount)'

UPDATE	EE
SET		EE.Field13			= CAST(EE.Field13 AS money) - CAST(SP.Field13 AS money)
FROM	DataIOGenericPayDed EE
INNER JOIN DataIOGenericPayDed SP
	ON	EE.mapJobID			= SP.mapJobID
	AND	EE.Field3			= SP.Field3
	AND	EE.KeyField3		= '1'
	AND	SP.KeyField3		= '2'
	AND	SP.mapActionCode	= 'T'
WHERE	EE.mapJobID			= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update EmployeeDrawAmount to zero draw amount for terms
SET	@varLogMsg	= 'Update EmployeeDrawAmount (Zero for Terms)'

UPDATE	DataIOGenericPayDed
SET		Field13			= '0.00'
WHERE	mapJobID		= @intJobID
	AND	mapActionCode	= 'T'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*
-- Remove EdmEndDates for Non-Terms
SET	@varLogMsg	= 'Remove EdmEndDates'

UPDATE	DataIOGenericPayDed  
SET		Field20			= NULL  
WHERE	mapJobID		= @intJobID  
	AND	mapActionCode	!= 'T'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/
/*
-- Add Commas to Accomodate Extra Fields
SET	@varLogMsg	= 'Add Commas to Field Layout'

UPDATE	DataIOGenericPayDed
SET		Field4		= ',,,' + Field4,
		Field5		= Field5 + ',,,,',
		Field7		= ',,,,,' + Field7
FROM	DataIOGenericPayDed
WHERE	mapJobID	= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/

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
