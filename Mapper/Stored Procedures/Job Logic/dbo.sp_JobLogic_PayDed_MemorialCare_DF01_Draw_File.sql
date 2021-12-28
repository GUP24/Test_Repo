CREATE PROCEDURE [stage].[sp_JobLogic_PayDed_MemorialCare_DF01_Draw_File]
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

Authors	:	Bobby Viall			09/20/2012

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_PayDed_MemorialCare_DF01_Draw_File'

/*
-- Update EmployeeDrawAmount to calculate semi-monthly amounts
SET	@varLogMsg	= 'Update EmployeeDrawAmount (Calculate Semi-Monthly Amounts)'

UPDATE	DataIOPayDedDetailCC
SET		PayrollEmployeeDrawAmount	= CAST(PayrollEmployeeDrawAmount AS int) / 2
WHERE	mapJobID					= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/

-- Update EmployeeDrawAmount to add decimals
SET	@varLogMsg	= 'Update EmployeeDrawAmount (Add Decimals)'

UPDATE	DataIOPayDedDetailCC
SET		PayrollEmployeeDrawAmount	= CONVERT(money, CAST(PayrollEmployeeDrawAmount AS money)/100)
WHERE	mapJobID					= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update EmployeeDrawAmount to combine EE & SP amounts
SET	@varLogMsg	= 'Update EmployeeDrawAmount (Combine EE & SP)'

UPDATE	EE
SET		EE.PayrollEmployeeDrawAmount	= CAST(EE.PayrollEmployeeDrawAmount AS money) + CAST(SP.PayrollEmployeeDrawAmount AS money),
		EE.PayrollSpouseEffDate			= SP.PayrollSpouseEffDate,
		EE.PayrollEmployeeRecInd		= SP.PayrollEmployeeRecInd
FROM	DataIOPayDedDetailCC EE
INNER JOIN DataIOPayDedDetailCC SP
	ON	EE.mapJobID				= SP.mapJobID
	AND	EE.PayrollEmployeeID	= SP.PayrollEmployeeID
	AND	EE.Filler1				= '1'
	AND	SP.Filler1				= '2'
WHERE	EE.mapJobID		= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update mapErrorCode to omit spouse records
SET	@varLogMsg	= 'Update mapErrorCode to omit spouse records'

UPDATE	SP
SET		SP.mapErrorCode			= '2'
FROM	DataIOPayDedDetailCC EE
INNER JOIN DataIOPayDedDetailCC SP
	ON	EE.mapJobID				= SP.mapJobID
	AND	EE.PayrollEmployeeID	= SP.PayrollEmployeeID
	AND	EE.Filler1				= '1'
	AND	SP.Filler1				= '2'
WHERE	EE.mapJobID		= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*
-- Update EmployeeDrawAmount to zero pad
SET	@varLogMsg	= 'Update EmployeeDrawAmount (Zero Pad)'

UPDATE	DataIOPayDedDetailCC
SET		PayrollEmployeeDrawAmount	= RIGHT(REPLICATE('0', 11) + Cast(PayrollEmployeeDrawAmount AS varchar), 11)
WHERE	mapJobID					= @intJobID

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
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN