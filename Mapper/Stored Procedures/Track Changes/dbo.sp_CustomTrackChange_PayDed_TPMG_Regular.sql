create procedure stage.sp_CustomTrackChange_PayDed_TPMG_Regular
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

Authors	:	Larry Huse			2/23/16 QC #197146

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



-- Set Error codes for zero amount records, so that they are not sent.
SET	@varLogMsg	= 'Error #85 -Error codes for zero InsuredBillAmount records, so that they are not sent.'

UPDATE	DO
SET		mapErrorCode			= '85'
FROM	DataIOGenericPayDed DO
inner join TPMGLargeCaseExtract LE
	on DO.KeyField1 = LE.EmployeeSSN
		and DO.KeyField2 = LE.RegularDeductionCode
		and DO.KeyField3 = LE.RegularTrailerType
WHERE	DO.mapJobID				= @intJobID
	AND	DO.mapErrorCode			IS NULL
	and dbo.mapCobol2Int(InsuredBillAmount) = 0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'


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
