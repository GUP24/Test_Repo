create procedure stage.sp_CustomTrackChange_PayDed_TSYS_DF01_Draw_File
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

Authors	:	Bobby Viall			08/28/2012

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_CustomTrackChange_PayDed_TSYS_DF01_Draw_File'


-- Update PayrollRecordType to reflect mapActionCode
SET	@varLogMsg	= 'Update PayrollRecordType to Reflect mapActionCode'

UPDATE	DataIOPayDedDetailAA  
SET		PayrollRecordType	= mapActionCode
WHERE	mapJobID			= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update EmployeeDrawAmount to zero draw amount for terms
SET	@varLogMsg	= 'Update EmployeeDrawAmount (Zero for Terms)'

UPDATE	DataIOPayDedDetailAA
SET		PayrollEmployeeDrawAmount	= 0
WHERE	mapJobID					= @intJobID
	AND	PayrollRecordType			= 'T'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Send Terms Once
SET	@varLogMsg	= 'Error #99 - Send Terms Once'

UPDATE	DO
SET		mapErrorCode			= '99'
FROM	DataIOPayDedDetailAA DO
INNER JOIN ArchiveDataIOPayDedDetailAA ADO
	ON 	DO.mapJobID 			= ADO.mapJobID
	AND	DO.PayrollEmployeeID	= ADO.PayrollEmployeeID
	AND	DO.Filler1				= ADO.Filler1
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


-- Remove Division Transfers
SET	@varLogMsg	= 'Error #89 - Remove Division Transfers'

UPDATE	DO
SET		mapErrorCode			= '39'
FROM	DataIOPayDedDetailAA DO
INNER JOIN ArchiveDataIOPayDedDetailAA ADO
	ON	DO.mapJobID				= ADO.mapJobID
	AND	DO.PayrollEmployeeID	= ADO.PayrollEmployeeID
	AND	DO.Filler1				= ADO.Filler1
	AND DO.mapDirectionFlag 	= ADO.mapDirectionFlag
WHERE	DO.mapJobID				= @intJobID
	AND	DO.BillGroupIdentifier != ADO.BillGroupIdentifier
	AND	DO.mapErrorCode			IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



--*** Final Formatting and Header Processing ***--

SET @varLogMsg = 'Update Draw Amount & Record Count in DataIO header table.'	

DECLARE	@intDrawAmtHdr		AS Int
DECLARE	@intHdrRecordCnt	AS Int

SELECT	@intDrawAmtHdr		= SUM(Cast(PayrollEmployeeDrawAmount AS Int))
FROM	DataIOPayDedDetailAA
WHERE	mapJobID			= @intJobID
	AND	mapActionCode		IS NOT NULL
	AND	mapErrorCode		IS NULL  
	AND	Filler1				= '1'   

SELECT	@intHdrRecordCnt	= Count(*)
FROM	DataIOPayDedDetailAA
WHERE	mapJobID			= @intJobID
	AND	mapActionCode		IS NOT NULL
	AND	mapErrorCode		IS NULL  
	AND	Filler1				= '1'   

UPDATE	DataIOPayDedHeader
SET		PayrollEmployeeDrawAmtHdr	= RIGHT(REPLICATE('0', 13) + Cast(@intDrawAmtHdr AS varchar), 13),
		PayrollInsuredCnt			= RIGHT(REPLICATE('0', 9) + Cast(@intHdrRecordCnt AS varchar), 9),
		PayrollHdrRecordCnt			= RIGHT(REPLICATE('0', 9) + Cast(@intHdrRecordCnt AS varchar), 9)
WHERE	mapJobID					= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update date formats in DataIO header table
SET @varLogMsg = 'Update date formats in DataIO header table.'

EXEC sp_br_DataIO_ChangeDateFormat	@intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollCycleDate', 994, 0
EXEC sp_br_DataIO_ChangeDateFormat	@intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollBillFromDate', 994, 0
EXEC sp_br_DataIO_ChangeDateFormat	@intClientID, @intJobID, 'DataIOPayDedHeader', 'PayrollBillToDate', 994, 0

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*
-- Update EmployeeDrawAmount to zero pad
SET	@varLogMsg	= 'Update EmployeeDrawAmount (Zero Pad)'

UPDATE	DataIOPayDedDetailAA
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
