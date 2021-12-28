create procedure stage.sp_CustomTrackChange_PayDed_NYClerks_DF01_Draw_File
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

Authors	:	Bobby Viall			04/12/2013

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_CustomTrackChange_PayDed_NYClerks_DF01_Draw_File'

/* lsh 5/3/17 - QC #206964 - Uncommented out the following send terms once code */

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


-- Update Field13 (EmployeeDrawAmount) to subtract termed SP amounts
SET	@varLogMsg	= 'Update Field7 (Deduction Amount)'

UPDATE	EE
SET		EE.Field7			= CAST(EE.Field7 AS int) - CAST(SP.Field7 AS int)
FROM	DataIOGenericPayDed EE
INNER JOIN DataIOGenericPayDed SP
	ON	EE.mapJobID			= SP.mapJobID
	AND	EE.KeyField2		= SP.KeyField2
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


-- Update mapErrorCode to omit spouse records
SET	@varLogMsg	= 'Update mapErrorCode to omit spouse records'

UPDATE	SP
SET		SP.mapErrorCode		= '2'
FROM	DataIOGenericPayDed EE
INNER JOIN DataIOGenericPayDed SP
	ON	EE.mapJobID			= SP.mapJobID
	AND	EE.KeyField2		= SP.KeyField2
	AND	EE.KeyField3		= '1'
	AND	SP.KeyField3		= '2'
WHERE	EE.mapJobID			= @intJobID
	AND	SP.mapErrorCode		IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update EmployeeDrawAmount to zero draw amount for terms
SET	@varLogMsg	= 'Update Deduction Amount (Zero for Terms)'

UPDATE	DataIOGenericPayDed
SET		Field7			= '0'
WHERE	mapJobID		= @intJobID
	AND	mapActionCode	= 'T'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update Field7 (Deduction Amt) to zero-padded format
SET	@varLogMsg	= 'Update Deduction Amount (zero-padded format)'

UPDATE	DataIOGenericPayDed
SET		Field7			= RIGHT(REPLICATE('0', 8) + Cast(Field7 AS varchar), 8)
WHERE	mapJobID		= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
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
