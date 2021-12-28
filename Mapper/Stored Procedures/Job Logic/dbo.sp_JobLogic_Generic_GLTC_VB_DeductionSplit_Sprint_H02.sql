CREATE PROCEDURE [STAGE].[sp_JobLogic_Generic_GLTC_VB_DeductionSplit_Sprint_H02]	
	(
			@intEmployersID  as int,   
        	@intJobsID    as int,  
        	@intLogLoadID  as int,  
        	@intTestMode  as int,  
        	@intAuditMode  as int,  
        	@intTrackChanges  as int  
	)

AS

/******************************************************************
Purpose :	This Proc will perform the Inbound GLTC/VB Deduction Split
			from Sprint to GLTC Payroll Deduct and VB - CCP

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Richard W Collins		11/24/2009

History:	Bobby Viall				03/03/2010
				moved DataOutCCPDeductionRemittance.DeductionAmount formatting to end to resolve issue with 
				converting strings with a dash (negative numbers) with leading zeros back to integers
								
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 42
	SET 	@intJobsID 			= 1305
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec sp_JobLogic_Generic_GLTC_VB_DeductionSplit_Sprint_H02	@intEmployersID, @intJobsID, @intLogLoadID, @intTestMode,0,0

*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varCycleDate			varchar(25)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
/*
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	
	SET 	@intEmployersID 	= 131
	SET 	@intJobsID 			= 1305
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/
SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Generic_GLTC_VB_DeductionSplit_Sprint_H02'


SET @varLogMsg = 'Clear DO tables'

DELETE FROM DataOutCCPDeductionRemittance 		WHERE mapJobsID = @intJobsID
DELETE FROM DataOutGLTCPayrollDeductHeader 		WHERE mapJobsID = @intJobsID
DELETE FROM DataOutGLTCPayrollDeductDetailAA 	WHERE mapJobsID = @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
-- Move all records from file into DataOutGLTCPayrollDeduct tables

SET @varLogMsg = 'Generic CONVERSION from DataInGeneric into GLTC Header'

INSERT INTO DataOutGLTCPayrollDeductHeader
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	LOB,
	CompanyID,
	CycleDate,
	InsuredCNT,
	Invoice,
	BillFromDate,
	BillToDate,
	DeliveryLayout,
	EmployeeDrawAmount,
	HeaderRecordCount,
	ControlNumber
)
SELECT
	@intEmployersID	,				--	mapEmployersID
	@intJobsID,						--	mapJobsID
	@intLogLoadID,					--	mapFileLoadLogID
	'GLTC',							-- 	LOB
	'SPRINT',						-- 	CompanyID
	Substring(Field1,13,10),		--	CycleDate
	Substring(Field1,24,9),			--	InsuredCNT
	Field2,							--	Invoice
	NULL,							--	BillFromDate
	NULL,							--	BillToDate
	'AA',							--	DeliveryLayout
	Substring(Field3,3,13),			--	EmployeeDrawAmount
	'0',							--	HeaderRecordCount,
	'029'							--	ControlNumber,
FROM	DataInGeneric DI
WHERE	DI.[mapJobsID]	= @intJobsID
	AND	DI.[Field1]		LIKE 'GLTC%'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



SET @varLogMsg = 'Generic CONVERSION from DataInGeneric into GLTC Detail'

INSERT INTO DataOutGLTCPayrollDeductDetailAA
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	EmployeeID,
	EmployeeDrawAmount,
	EEActualDrawAmount,
	RecordType
)
SELECT
	@intEmployersID	,				--	mapEmployersID
	@intJobsID,						--	mapJobsID
	@intLogLoadID,					--	mapFileLoadLogID
	Substring(Field1,1,20),			--	EmployeeID
	Substring(Field1,22,11),		--	EmployeeDrawAmount
	Field2,							--	EEActualDrawAmount
	Field3							--	RecordType
FROM	DataInGeneric DI
WHERE	DI.[mapJobsID]	= @intJobsID
	AND	DI.[Field1]		NOT LIKE 'GLTC%'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
			


SET @varLogMsg = 'Save CycleDate in Header for VB records'

SELECT 	@varCycleDate	= SUBSTRING(REPLACE(CycleDate,'-',''),3,6)
FROM	DataOutGLTCPayrollDeductHeader
WHERE	[mapJobsID]		= @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
		
	

SET @varLogMsg = 'Add PersonsID to DataOutGLTCPayrollDeductDetailAA'

UPDATE	DO
SET		PersonsID				= PC.PersonsID
FROM	DataOutGLTCPayrollDeductDetailAA DO
INNER JOIN PersonsCampus PC
	ON	REPLACE(PC.SSN,'-','')	= DO.EmployeeID
WHERE	DO.[mapJobsID]			= @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	


SET @varLogMsg = 'Tag AdditionalInformation with GLTC for GLTC records'

UPDATE	DO
SET		AdditionalInformation	= 'GLTC'
FROM	PersonsCampus PC
INNER JOIN PersonCoverageCampus PCC
	ON	PC.PersonsID			= PCC.PersonsID
INNER JOIN camProducts PROD
	ON	PROD.ProductsID			= PCC.ProductsID
	AND PROD.EmployerKey		= '43'
INNER JOIN DataOutGLTCPayrollDeductDetailAA DO
	ON	DO.PersonsID			= PC.PersonsID
WHERE	DO.[mapJobsID]			= @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	
	
SET @varLogMsg = 'Tag AdditionalInformation with VB or GLTCVB for VB-only records and GLTC-VB combined records'
	
UPDATE	DO
SET		AdditionalInformation	= ISNULL(AdditionalInformation,'') + 'VB'
FROM	PersonsCampus PC
INNER JOIN PersonCoverageCampus PCC
	ON	PC.PersonsID			= PCC.PersonsID
INNER JOIN camProducts PROD
	ON	PROD.ProductsID			= PCC.ProductsID
	AND PROD.EmployerKey IN ('57','70')
INNER JOIN DataOutGLTCPayrollDeductDetailAA DO
	ON	DO.PersonsID			= PC.PersonsID
WHERE	DO.mapJobsID			= @intJobsID
	AND	PCC.CoverageBeginDate	<= @varCycleDate

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


-- Copy VB & GLTCVB records from DataOutGLTCPayrollDeductDetailAA to DataOutCCPDeductionRemittance table

SET @varLogMsg = 'Insert VB and GLTCVB records into CCP Table'	

INSERT INTO DataOutCCPDeductionRemittance
(
	mapEmployersID,	
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	RecordType,
	EmployeeName,
	EmployeeID,
	GroupIdentifier,
	DivisionSection,
	PayFrequency,
	PayrollDeductionDate,
	DeductionAmount,
	ProductType,
	AdditionalInformation
)
SELECT
	@intEmployersID	,														--	mapEmployersID
	@intJobsID,																--	mapJobsID
	@intLogLoadID,															--	mapFileLoadLogID
	DO.PersonsID,															--	PersonsID
	'D',																	--  RecordType
	PC.LastName + ', ' + PC.FirstName + ' ' + IsNull(PC.MiddleName,''),		--  EmployeeName
	DO.EmployeeID,															--  EmployeeID
	'08505177',																--  GroupIdentifier
	'0000',																	--	DivisionSection
	'14',																	--	PayFrequency
	@varCycleDate,															--  PayrollDeductionDate
	dbo.mapCobol2Int(DO.EEActualDrawAmount),								--	DeductionAmount
	'STD',																	--	ProductType
	AdditionalInformation													--	AdditionalInformation
FROM	DataOutGLTCPayrollDeductDetailAA DO
INNER JOIN PersonsCampus PC
	ON	DO.PersonsID				= PC.PersonsID
WHERE	DO.mapJobsID				= @intJobsID
	AND	DO.AdditionalInformation	LIKE '%VB%'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'Remove VB-only Records from DataOutGLTCPayrollDeductDetailAA'

DELETE 
FROM	DataOutGLTCPayrollDeductDetailAA
WHERE	mapJobsID						= @intJobsID
	AND	AdditionalInformation			= 'VB'
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


-- Process deductions
/*
Bring PayPeriodCostPost from Campus to #tVB for VB products
Convert tVB.PayPeriodCostPost (Decimal) to a BigInt to subtract from converted COBOL values

Process deductions in DataOutGLTCPayrollDeductDetailAA
	Leave EEActualDrawAmount alone in DataOutGLTCPayrollDeductDetailAA for GLTC-only and NULL AdditionalInformation records
	Subtract tVB.PayPeriodCostPost from DataOutGLTCPayrollDeductDetailAA.EEActualDrawAmount for GLTCVB records to calcualte GLTC deduction

Process deductions in DataOutCCPDeductionRemittance
	Move tVB.PayPeriodCostPost into DataOutCCPDeductionRemittance.DeductionAmount for VB and GLTCVB records to reflect VB deduction
*/

SET @varLogMsg = 'Move VB deductions to temp table'

CREATE TABLE #tVB
(
	RecordID int identity(1,1),
	PersonsID int,
	PayPeriodCostPost varchar(20)
)

INSERT INTO #tVB
SELECT  PC.PersonsID, PCC.PayPeriodCostPost
FROM	PersonsCampus PC
INNER JOIN PersonCoverageCampus PCC
	ON	PC.PersonsID			= PCC.PersonsID
INNER JOIN camProducts PROD
	ON	PROD.ProductsID			= PCC.ProductsID
	AND PROD.EmployerKey		IN ('57','70')
INNER JOIN DataOutGLTCPayrollDeductDetailAA DO
	ON	DO.PersonsID			= PC.PersonsID
WHERE	DO.[mapJobsID]			= @intJobsID
	AND	PCC.CoverageBeginDate	<= @varCycleDate

UPDATE	#tVB
SET		PayPeriodCostPost = REPLACE(PayPeriodCostPost, '.', '')


SET @varLogMsg = 'Update GLTCVB deductions for DataOutGLTCPayrollDeductDetailAA'	

UPDATE	DO
SET		EEActualDrawAmount			= CASE
										WHEN dbo.mapCobol2Int(DO.EEActualDrawAmount) - CONVERT(Int, tVB.PayPeriodCostPost) < 0 
											THEN RIGHT(REPLICATE('0', 11) + dbo.mapInt2Cobol(0), 11)
										ELSE RIGHT(REPLICATE('0', 11) + dbo.mapInt2Cobol(dbo.mapCobol2Int(DO.EEActualDrawAmount) - CONVERT(Int, tVB.PayPeriodCostPost)), 11)
									  END
FROM	DataOutGLTCPayrollDeductDetailAA DO
INNER JOIN #tVB tVB
	ON	DO.PersonsID				= tVB.PersonsID
WHERE	DO.mapJobsID				= @intJobsID
	AND	DO.AdditionalInformation	= 'GLTCVB'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Update GLTCVB deductions for DataOutCCPDeductionRemittance'	

UPDATE	DO
SET		DeductionAmount				= tVB.PayPeriodCostPost
FROM	DataOutCCPDeductionRemittance DO
INNER JOIN #tVB tVB
	ON	DO.PersonsID				= tVB.PersonsID
WHERE	DO.mapJobsID				= @intJobsID
	AND	DO.AdditionalInformation	= 'GLTCVB'

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


DROP TABLE #tVB
	
	

/*************************************************************************
		Set Header/Trailer Record Counts and Deduction Totals
*************************************************************************/
DECLARE @intGLTCCount as Int
DECLARE @intVBCount as Int
DECLARE @intGLTCDeductionTotal as Int
DECLARE @intVBDeductionTotal as Int


SET @varLogMsg = 'Count Records - GLTC'

SELECT	@intGLTCCount	= COUNT(*)
FROM	DataOutGLTCPayrollDeductDetailAA DO
WHERE	DO.[mapJobsID]	= @intJobsID
	AND	DO.[ErrorFlag]	IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
SET @varLogMsg = 'Apply Record Count - GLTC'

UPDATE	DO
SET		HeaderRecordCount	= @intGLTCCount
FROM	DataOutGLTCPayrollDeductHeader DO
WHERE	DO.[mapJobsID]		= @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
SET @varLogMsg = 'Sum deductions - VB'

SELECT	@intVBDeductionTotal	= SUM(CAST(DeductionAmount as int))
FROM	DataOutCCPDeductionRemittance
WHERE	mapJobsID				= @intJobsID
	AND	ErrorFlag				IS NULL

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


SET @varLogMsg = 'Format all deductions for DataOutCCPDeductionRemittance to include leading zeros'	

UPDATE	DO
SET		DeductionAmount				= RIGHT(REPLICATE('0', 6) + DO.DeductionAmount, 6)
FROM	DataOutCCPDeductionRemittance DO
WHERE	DO.mapJobsID				= @intJobsID

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	

SET @varLogMsg = 'Insert DataOutCCPDeductionRemittanceTrailer record'	

INSERT INTO DataOutCCPDeductionRemittanceTrailer
(
	mapEmployersID,	
	mapJobsID,
	mapFileLoadLogID,
	RecordType,
	LastRecordIdentifier,
	DeductionAmount
)
SELECT
	@intEmployersID	,														--	mapEmployersID
	@intJobsID,																--	mapJobsID
	@intLogLoadID,															--	mapFileLoadLogID
	'T',																	--  RecordType
	'999999999',															--  LastRecordIdentifier
	RIGHT(REPLICATE('0', 9) + CAST(@intVBDeductionTotal AS varchar), 9)		--	DeductionAmount

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN