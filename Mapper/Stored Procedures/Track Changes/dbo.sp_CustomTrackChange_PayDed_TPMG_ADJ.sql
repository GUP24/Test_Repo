create procedure stage.sp_CustomTrackChange_PayDed_TPMG_ADJ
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

Authors	:	Larry Huse			9/23/15 QC #197146

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = OBJECT_SCHEMA_NAME(@@procid)+'.'+object_name(@@procid)

SET	@varLogMsg	= 'Update mapActionCode if the Termination Date was set in the TPMGLargeCaseExtract'

UPDATE	DO
SET		MapActionCode	= 'T'
FROM	DataIOGenericPayDed DO
inner join TPMGLargeCaseExtract LE
	on DO.KeyField1 = LE.EmployeeSSN
		and DO.KeyField2 = LE.AdjustmentDeductionCode
		and DO.KeyField3 = LE.AdjustmentTrailerType
WHERE	DO.mapJobID				= @intJobID
	AND	DO.mapErrorCode			IS NULL
	and LE.EmployeeTermDate is not null


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Set Error codes for zero amount records, so that they are not sent.
SET	@varLogMsg	= 'Error #95 -Error codes for zero InsuredAdjustmentAmount records, so that they are not sent.'

UPDATE	DO
SET		mapErrorCode			= '95'
FROM	DataIOGenericPayDed DO
inner join TPMGLargeCaseExtract LE
	on DO.KeyField1 = LE.EmployeeSSN
		and DO.KeyField2 = LE.AdjustmentDeductionCode
		and DO.KeyField3 = LE.AdjustmentTrailerType
WHERE	DO.mapJobID				= @intJobID
	AND	DO.mapErrorCode			IS NULL
	and (LE.EmployeeRecordIndicator = 1 and EmployerEmployeeInd = 'EE' and dbo.mapCobol2Int(InsuredAdjustmentAmount) = 0)

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Send Terms Once
SET	@varLogMsg	= 'Error #90 - Send Terms only if the amount that was terminated was not 0'

UPDATE	DO
SET		mapErrorCode			= '90'
FROM	DataIOGenericPayDed DO
INNER JOIN ArchiveDataIOGenericPayDed ADO
	ON 	DO.mapJobID 					= ADO.mapJobID
	AND	DO.KeyField1					= ADO.KeyField1				-- EmployeeSSN
	AND	DO.KeyField2					= ADO.KeyField2				-- DeductionCode
	AND	DO.KeyField3					= ADO.KeyField3				-- TypeCode
	AND DO.mapDirectionFlag 			= ADO.mapDirectionFlag
	AND isnull(ADO.mapActionCode,'~')	!= 'T'
WHERE	DO.mapJobID				= @intJobID
	AND	DO.mapErrorCode			IS NULL
	AND DO.mapActionCode		= 'T'
	and DO.Field4				= '000000000000'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


-- Send Terms Once
SET	@varLogMsg	= 'Error #99 - Send Terms Once'

UPDATE	DO
SET		mapErrorCode			= '99'
FROM	DataIOGenericPayDed DO
INNER JOIN ArchiveDataIOGenericPayDed ADO
	ON 	DO.mapJobID 			= ADO.mapJobID
	AND	DO.KeyField1			= ADO.KeyField1				-- EmployeeSSN
	AND	DO.KeyField2			= ADO.KeyField2				-- DeductionCode
	AND	DO.KeyField3			= ADO.KeyField3				-- TypeCode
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

select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET	@varLogMsg	= 'Error #98 - Send Zero Insured Adjustment Amounts Only if not in data file'

UPDATE	DO
SET		mapErrorCode			= '98'
FROM	DataIOGenericPayDed DO
inner join TPMGLargeCaseExtract LE
	on DO.KeyField1 = LE.EmployeeSSN
		and DO.KeyField2 = LE.AdjustmentDeductionCode
		and DO.KeyField3 = LE.AdjustmentTrailerType
WHERE	DO.mapJobID				= @intJobID
	AND	DO.mapErrorCode			IS NULL
	--AND DO.mapActionCode		= 'T'
	and dbo.mapCobol2Int(LE.InsuredAdjustmentAmount) = 0


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg





-- Update Field6 to reflect mapActionCode
SET	@varLogMsg	= 'Update DeductionReason to Reflect mapActionCode'

UPDATE	DataIOGenericPayDed  
SET		Field6			= CASE	mapActionCode
								WHEN 'N' THEN 'ADD'
								when 'T' then 'TERM'
								ELSE 'CHANGE'
							END
WHERE	mapJobID		= @intJobID  
	AND	mapErrorCode	IS NULL
	and mapRecordType = 'D'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



--SET	@varLogMsg	= 'Update Add deduction reasons to ADD from Change if the record previously existed in the file and was 0 amount'

--UPDATE	DO
--SET		Field6			= 'ADD'
--FROM	DataIOGenericPayDed DO
--INNER JOIN ArchiveDataIOGenericPayDed ADO
--	ON 	DO.mapJobID 			= ADO.mapJobID
--	AND	DO.KeyField1			= ADO.KeyField1				-- EmployeeSSN
--	AND	DO.KeyField2			= ADO.KeyField2				-- DeductionCode
--	AND	DO.KeyField3			= ADO.KeyField3				-- TypeCode
--	and ADO.Field4				= '000000000000'
--WHERE	DO.mapJobID				= @intJobID
--	and DO.mapActionCode		= 'C'
--	AND	DO.mapErrorCode			IS NULL
--	and DO.mapRecordType = 'D'

--IF @@ERROR != 0 
--	BEGIN
--		SET		@intError = 10
--		GOTO 	ERRORHANDLER
--	END

--select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'

--EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg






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
