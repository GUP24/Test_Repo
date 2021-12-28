create procedure stage.sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Claim
							(
								@intJobID 				int,
								@intJobRunLogID			int,
								@intDirectionFlagSource	int,
								@intDirectionFlagDest	int
							)


AS


/******************************************************************
Purpose :	This Proc will copy the DataIO tables created from BAS.
			Table(s):	DataIOClaim				
						DataIOClaimStatus		
						DataIOClaimantInfo		
						DataIOClaimPayment		
						DataIOClaimPaymentDetail	
						DataIOClaimPaymentStatus	
						DataIOComponentPayee		
						DataIOIndividualAgreement 
						DataIOIndividualPlan		
						DataIOInsuredClaimInfo	
						DataIOLTDClaimCoverage	
						DataIOSTDClaimCoverage	
						DataIOPolicyDivision

Inputs  :   mapJobID
			mapJobRunLogID
			mapDirectionFlag (source)
			mapDirectionFlag (destination)
		
Returns :   None

Authors	:	Jeremy Gannaway			12/21/2010

History:	Jeremy Gannaway			02/09/2010
				-Added DataIOPolicyDivision

Notes:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

SET		@varSPName = 'sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Claim'

/******************************************************************
 Copy the DataIOClaim table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOClaim table'

SELECT	*
INTO	#tmpDataIOClaim
FROM	DataIOClaim
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClaim
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOClaim DROP COLUMN mapRecordID

INSERT INTO	DataIOClaim
SELECT	*
FROM	#tmpDataIOClaim

DROP TABLE	#tmpDataIOClaim

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
/******************************************************************
 Copy the DataIOClaimantInfo table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOClaimantInfo table'

SELECT	*
INTO	#tmpDataIOClaimantInfo
FROM	DataIOClaimantInfo
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClaimantInfo
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOClaimantInfo DROP COLUMN mapRecordID

INSERT INTO	DataIOClaimantInfo
SELECT	*
FROM	#tmpDataIOClaimantInfo

DROP TABLE	#tmpDataIOClaimantInfo

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
	
/******************************************************************
 Copy the DataIOClaimPayment table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOClaimPayment table'

SELECT	*
INTO	#tmpDataIOClaimPayment
FROM	DataIOClaimPayment
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClaimPayment
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOClaimPayment DROP COLUMN mapRecordID

INSERT INTO	DataIOClaimPayment
SELECT	*
FROM	#tmpDataIOClaimPayment

DROP TABLE	#tmpDataIOClaimPayment

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END

/******************************************************************
 Copy the DataIOClaimPaymentDetail table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOClaimPaymentDetail table'

SELECT	*
INTO	#tmpDataIOClaimPaymentDetail
FROM	DataIOClaimPaymentDetail
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClaimPaymentDetail
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOClaimPaymentDetail DROP COLUMN mapRecordID

INSERT INTO	DataIOClaimPaymentDetail
SELECT	*
FROM	#tmpDataIOClaimPaymentDetail

DROP TABLE	#tmpDataIOClaimPaymentDetail

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END
	
/******************************************************************
 Copy the DataIOClaimPaymentStatus table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOClaimPaymentStatus table'

SELECT	*
INTO	#tmpDataIOClaimPaymentStatus
FROM	DataIOClaimPaymentStatus
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClaimPaymentStatus
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOClaimPaymentStatus DROP COLUMN mapRecordID

INSERT INTO	DataIOClaimPaymentStatus
SELECT	*
FROM	#tmpDataIOClaimPaymentStatus

DROP TABLE	#tmpDataIOClaimPaymentStatus

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END

/******************************************************************
 Copy the DataIOClaimStatus table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOClaimStatus table'

SELECT	*
INTO	#tmpDataIOClaimStatus
FROM	DataIOClaimStatus
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOClaimStatus
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOClaimStatus DROP COLUMN mapRecordID

INSERT INTO	DataIOClaimStatus
SELECT	*
FROM	#tmpDataIOClaimStatus

DROP TABLE	#tmpDataIOClaimStatus

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END
	
/******************************************************************
 Copy the DataIOComponentPayee table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOComponentPayee table'

SELECT	*
INTO	#tmpDataIOComponentPayee
FROM	DataIOComponentPayee
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOComponentPayee
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOComponentPayee DROP COLUMN mapRecordID

INSERT INTO	DataIOComponentPayee
SELECT	*
FROM	#tmpDataIOComponentPayee

DROP TABLE	#tmpDataIOComponentPayee

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END

/******************************************************************
 Copy the DataIOIndividualAgreement table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOIndividualAgreement table'

SELECT	*
INTO	#tmpDataIOIndividualAgreement
FROM	DataIOIndividualAgreement
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOIndividualAgreement
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOIndividualAgreement DROP COLUMN mapRecordID

INSERT INTO	DataIOIndividualAgreement
SELECT	*
FROM	#tmpDataIOIndividualAgreement

DROP TABLE	#tmpDataIOIndividualAgreement

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8
		GOTO ERRORHANDLER
	END

/******************************************************************
 Copy the DataIOIndividualPlan table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOIndividualPlan table'

SELECT	*
INTO	#tmpDataIOIndividualPlan
FROM	DataIOIndividualPlan
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOIndividualPlan
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOIndividualPlan DROP COLUMN mapRecordID

INSERT INTO	DataIOIndividualPlan
SELECT	*
FROM	#tmpDataIOIndividualPlan

DROP TABLE	#tmpDataIOIndividualPlan

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9
		GOTO ERRORHANDLER
	END
	
/******************************************************************
 Copy the DataIOInsuredClaimInfo table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOInsuredClaimInfo table'

SELECT	*
INTO	#tmpDataIOInsuredClaimInfo
FROM	DataIOInsuredClaimInfo
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOInsuredClaimInfo
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOInsuredClaimInfo DROP COLUMN mapRecordID

INSERT INTO	DataIOInsuredClaimInfo
SELECT	*
FROM	#tmpDataIOInsuredClaimInfo

DROP TABLE	#tmpDataIOInsuredClaimInfo

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10
		GOTO ERRORHANDLER
	END
	
/******************************************************************
 Copy the DataIOLTDClaimCoverage table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOLTDClaimCoverage table'

SELECT	*
INTO	#tmpDataIOLTDClaimCoverage
FROM	DataIOLTDClaimCoverage
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOLTDClaimCoverage
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOLTDClaimCoverage DROP COLUMN mapRecordID

INSERT INTO	DataIOLTDClaimCoverage
SELECT	*
FROM	#tmpDataIOLTDClaimCoverage

DROP TABLE	#tmpDataIOLTDClaimCoverage

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11
		GOTO ERRORHANDLER
	END
	
/******************************************************************
 Copy the DataIOSTDClaimCoverage table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOSTDClaimCoverage table'

SELECT	*
INTO	#tmpDataIOSTDClaimCoverage
FROM	DataIOSTDClaimCoverage
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOSTDClaimCoverage
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOSTDClaimCoverage DROP COLUMN mapRecordID

INSERT INTO	DataIOSTDClaimCoverage
SELECT	*
FROM	#tmpDataIOSTDClaimCoverage

DROP TABLE	#tmpDataIOSTDClaimCoverage

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12
		GOTO ERRORHANDLER
	END
	
/******************************************************************
 Copy the DataIOPolicyDivision table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOPolicyDivision table'

SELECT	*
INTO	#tmpDataIOPolicyDivision
FROM	DataIOPolicyDivision
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOPolicyDivision
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOPolicyDivision DROP COLUMN mapRecordID

INSERT INTO	DataIOPolicyDivision
SELECT	*
FROM	#tmpDataIOPolicyDivision

DROP TABLE	#tmpDataIOPolicyDivision

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 13
		GOTO ERRORHANDLER
	END

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1  THEN 'Error - There was a problem copying DataIOClaim records. '
			WHEN 2  THEN 'Error - There was a problem copying DataIOClaimStatus records. '
			WHEN 3  THEN 'Error - There was a problem copying DataIOClaimantInfo records. '
			WHEN 4  THEN 'Error - There was a problem copying DataIOClaimPayment records. '
			WHEN 5  THEN 'Error - There was a problem copying DataIOClaimPaymentDetail records. '
			WHEN 6  THEN 'Error - There was a problem copying DataIOClaimPaymentStatus records. '
			WHEN 7  THEN 'Error - There was a problem copying DataIOComponentPayee records. '
			WHEN 8  THEN 'Error - There was a problem copying DataIOIndividualAgreement records. '
			WHEN 9  THEN 'Error - There was a problem copying DataIOIndividualPlan records. '
			WHEN 10 THEN 'Error - There was a problem copying DataIOInsuredClaimInfo records. '
			WHEN 11 THEN 'Error - There was a problem copying DataIOLTDClaimCoverage records. '
			WHEN 12 THEN 'Error - There was a problem copying DataIOSTDClaimCoverage records. '	
			WHEN 13 THEN 'Error - There was a problem copying DataIOPolicyDivision records. '	
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
