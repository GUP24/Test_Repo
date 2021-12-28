create procedure stage.sp_CustomTrackChange_PayDed_MemorialCare_DF01_Draw_File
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

Authors	:	Bobby Viall			09/20/2012

History	:	Bobby Viall			03/01/2013
				Added SendTermsOnce	logic
				Added logic to omit spouse records that are added back as terms

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_CustomTrackChange_PayDed_MemorialCare_DF01_Draw_File'


-- Update PayrollRecordType to reflect mapActionCode
SET	@varLogMsg	= 'Update PayrollRecordType to Reflect mapActionCode'

UPDATE	DataIOPayDedDetailCC  
SET		PayrollRecordType	= mapActionCode
WHERE	mapJobID			= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update EmployeeDrawAmount to subtract termed SP amounts
SET	@varLogMsg	= 'Update EmployeeDrawAmount (Subtract Termed SP)'

UPDATE	EE
SET		EE.PayrollEmployeeDrawAmount	= CAST(EE.PayrollEmployeeDrawAmount AS money) - CAST(SP.PayrollEmployeeDrawAmount AS money)
FROM	DataIOPayDedDetailCC EE
INNER JOIN DataIOPayDedDetailCC SP
	ON	EE.mapJobID				= SP.mapJobID
	AND	EE.PayrollEmployeeID	= SP.PayrollEmployeeID
	AND	EE.Filler1				= '1'
	AND	SP.Filler1				= '2'
	AND	SP.mapActionCode		= 'T'
WHERE	EE.mapJobID		= @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Update EmployeeDrawAmount to zero draw amount for terms
SET	@varLogMsg	= 'Update EmployeeDrawAmount (Zero for Terms)'

UPDATE	DataIOPayDedDetailCC
SET		PayrollEmployeeDrawAmount	= '0.00'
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
SET		mapErrorCode				= '99'
FROM	DataIOPayDedDetailCC DO
INNER JOIN ArchiveDataIOPayDedDetailCC ADO
	ON 	DO.mapJobID 				= ADO.mapJobID
	AND	DO.PayrollEmployeeID		= ADO.PayrollEmployeeID
	AND	DO.PayrollEmployeeRecInd	= ADO.PayrollEmployeeRecInd
	AND	DO.Filler2					= ADO.Filler2
	AND DO.mapDirectionFlag 		= ADO.mapDirectionFlag
	AND DO.mapActionCode			= ADO.mapActionCode
	AND DO.mapActionCode			= 'T'
WHERE	DO.mapJobID					= @intJobID
	AND	DO.mapErrorCode				IS NULL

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
	AND	SP.mapErrorCode			IS NULL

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


--*** Final Header Processing ***--

SET @varLogMsg = 'Update Draw Amount & Record Count in DataIO header table.'	

DECLARE	@intDrawAmtHdr		money
DECLARE	@intHdrRecordCnt	int
DECLARE @varPayrollInvoice	varchar(11), @recordCount int, @recordPosition int

CREATE TABLE #tmp(recordPosition int identity(1,1), PayrollInvoice	varchar(11))

INSERT INTO #tmp(PayrollInvoice)
	SELECT 	'099500-0001'	UNION ALL
	SELECT 	'099500-0002'	UNION ALL
	SELECT 	'099500-0003'	UNION ALL
	SELECT 	'099500-0004'	UNION ALL
	SELECT 	'099500-0005'	UNION ALL
	SELECT 	'099847-0001'

SELECT	@recordCount = count(*), @recordPosition = 1 FROM #tmp

WHILE (@recordPosition <= @recordCount)
	BEGIN
		SELECT	@varPayrollInvoice	= PayrollInvoice 
		FROM	#tmp
		WHERE	recordPosition		= @recordPosition
		
		SELECT	@intDrawAmtHdr		= SUM(Cast(PayrollEmployeeDrawAmount AS money))
		FROM	DataIOPayDedDetailCC
		WHERE	mapJobID			= @intJobID
			AND mapErrorCode		IS NULL
			AND	Filler2				= @varPayrollInvoice

		SELECT	@intHdrRecordCnt	= Count(*)
		FROM	DataIOPayDedDetailCC
		WHERE	mapJobID			= @intJobID
			AND mapErrorCode		IS NULL
			AND	Filler2				= @varPayrollInvoice
		
		UPDATE	DataIOPayDedHeader
		SET		PayrollEmployeeDrawAmtHdr	= @intDrawAmtHdr,
				PayrollInsuredCnt			= @intHdrRecordCnt,
				PayrollHdrRecordCnt			= @intHdrRecordCnt
		WHERE	mapJobID					= @intJobID
			AND mapErrorCode				IS NULL
			AND	PayrollInvoice				= @varPayrollInvoice
		
		SET	@recordPosition = @recordPosition + 1
	END

DROP TABLE #tmp

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
