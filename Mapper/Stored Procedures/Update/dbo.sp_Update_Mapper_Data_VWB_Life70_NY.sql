CREATE PROCEDURE stage.sp_Update_Mapper_Data_VWB_Life70_NY
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS


/******************************************************************
Purpose :	This Proc will do the final data prep for loading VWB coverages
			for a given client

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		Created		09/19/2006

History:	Richard W Collins		Modified	11/06/2006
			For EE with Future effective coverage AND a new Opt out:
			Cancel the future effective coverage by setting the eeApprovalFlag = 4
			and set Reason Text to indicate Mapper denied the coverage per the H02 interface
			Uses mapExecuteStatements to update Campus
			
			Richard W Collins		Modified	12/26/2006	TD #1662 (BAEDI)
			Added logic to mark all DataIn records transaction types correctly as Add, Change or Delete.
			Added date logic to set AppPersonCoverage records according to the transaction type.
			
			
			Richard W Collins		Modified	08/27/2007	TD #2441 (BAEDI)	
			Added for NY loads
			
			Richard W Collins		Modified	02/11/2008	TD #2859 (BAEDI)
			Added registry key to freeze updates for D records on termination per Mohawk/Dal-Tile
			
			Richard W Collins		Modified	03/26/2008	TD #2900 (BAEDI)
			Added registry key to ignore zero deduction amounts for non-active EE
			
			Richard W Collins		Modified	08/11/2008	TD #3081 (BAEDI)
			Added logic to ignore deductions within a specified amount for SDCC
			(using new registry key)
			

Notes:		

Sample:

exec 		sp_Update_Mapper_Data_VWB_Life70_NY 	92, 1091
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE	@varErrorType 			as char(1)
DECLARE	@intInternalReview 		as int
DECLARE	@intExternalReview 		as int
DECLARE @intLogLoadID			as int
DECLARE	@intEncounteredError	as int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 92
	SET @intJobsID 				= 1091
*/

SET	@intEncounteredError = 0

DECLARE @varLogMsg				varchar(200)
DECLARE @varStoredProc			varchar(50)



SET @varStoredProc = 'sp_Update_Mapper_Data_VWB_Life70_NY'


/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT


/******************************************************************
	 Mark all 50 tables as processed
******************************************************************/

SET @varLogMsg = 'Mark all 50 tables as processed - Persons50'

UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	Persons50 X
WHERE	X.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
SET @varLogMsg = 'Mark all 50 tables as processed - PersonSalaryValue50'

UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	PersonSalaryValue50 X
WHERE	X.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
SET @varLogMsg = 'Mark all 50 tables as processed - PersonOrgValue50'

UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	PersonOrgValue50 X
WHERE	X.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	

SET @varLogMsg = 'Mark all 50 tables as processed - PersonOrgDateValue50'

UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	PersonOrgDateValue50 X
WHERE	X.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	

SET @varLogMsg = 'Mark all 50 tables as processed - PersonInfoValue50'

UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	PersonInfoValue50 X
WHERE	X.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/******************************************************************
	 TD #2386 (BAEDI)
	 Trim PersonCoverageCampus - Load Product IDs into Temp Table
******************************************************************/
SET @varLogMsg = 'Load ProductIDs from File into Temp Table'	

CREATE TABLE #tProd
(
	ProductsID int
)

INSERT into #tProd
SELECT DISTINCT ProductTypePlanCode
FROM 	DataInVWBLife70 DI
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/******************************************************************
	 TD #2386 (BAEDI)
	 Trim PersonCoverageCampus - Remove unused ProductID Records from Coverage Table
******************************************************************/

SET @varLogMsg = 'Remove PersonCoverageCampus records with ProductIDs not in Temp Table'	

DELETE PCC
FROM	PersonCoverageCampus PCC
			left join #tProd t
				on t.ProductsID = pcc.ProductsID
WHERE	t.ProductsID IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/******************************************************************
	 TD #2386 (BAEDI)
	 Trim NextYearPersonCoverageCampus - Remove unused ProductID Records from Coverage Table
******************************************************************/

SET @varLogMsg = 'Remove NextYearPersonCoverageCampus records with ProductIDs not in Temp Table'	

DELETE PCC
FROM	NextYearPersonCoverageCampus PCC
			left join #tProd t
				on t.ProductsID = pcc.ProductsID
WHERE	t.ProductsID IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

DROP TABLE #tProd

/******************************************************************
	 TD #1662 (BAEDI)
	 Determine Actual Transaction Type Codes
******************************************************************/
SET @varLogMsg = 'Clear existing TransactionTypes'

UPDATE	DI
SET		[TransactionType] = NULL
FROM	DataInVWBLife70 DI
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/******************************************************************
	 Additions (New Coverages)
******************************************************************/
SET @varLogMsg = 'Update TransactionType for Additions (New Coverages)'

UPDATE	DI
SET		TransactionType = 'A'
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		LEFT JOIN NextYearPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		LEFT JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		LEFT JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID
AND		PCC.[PersonsCoverageID] IS NULL
AND		ISNULL(DI.[TransactionType],'') = ''
AND		DI.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/******************************************************************
	 Additions (Existing Coverage is Opt-Out)
******************************************************************/
SET @varLogMsg = 'Update TransactionType for Additions (Existing Coverage is Opt-Out)'

UPDATE	DI
SET		TransactionType = 'A'
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN NextYearPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID
AND		OPT.[OptOutFlag] = 1
AND		ISNULL(DI.[TransactionType],'') = ''
AND		DI.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/******************************************************************
	 Changes (Existing Coverages)
******************************************************************/
SET @varLogMsg = 'Update TransactionType for Changes (Existing Coverages)'

UPDATE	DI
SET		TransactionType = 'C'
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN NextYearPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID
AND		OPT.[OptOutFlag] = 0
AND		ISNULL(DI.[TransactionType],'') = ''
AND		DI.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/******************************************************************
	 Deletions (Existing Coverages)
******************************************************************/

SET @varLogMsg = 'Update TransactionType for Deletions (Existing Coverages)'

UPDATE	DI
SET		TransactionType = 'D'
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
WHERE	P.[mapJobsID] = @intJobsID
AND		DI.[ErrorFlag] IS NULL
AND		DI.DeductionAmt = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/******************************************************************
	 Effective Date Logic
******************************************************************/

DECLARE @varVWBDateLogic as varchar(255)
DECLARE @varSPEXECName as varchar(255)

EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'VWB_EffectiveDateLogic', @varVWBDateLogic OUTPUT		

IF(ISNULL(@varVWBDateLogic,'') != '')
BEGIN
	SET @varLogMsg = 'Execute Custom VWB Date Logic: ' + @varVWBDateLogic

	SET	@varSPEXECName = 'EXEC ' + @varVWBDateLogic + ' ' + Cast(@intJobsID as varchar)

	EXEC (@varSPEXECName)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
END
ELSE
BEGIN
	SET @varLogMsg = 'Execute NO Custom VWB Date Logic '
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
END


/******************************************************************
	 Mark as Processed any Deletions without a Coverage record in
	 Campus
******************************************************************/

SET @varLogMsg = 'Mark AppPersonCoverage50 as processed for deletions without Coverage in Campus'

UPDATE	APC
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode
		LEFT JOIN NextYearPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
WHERE	P.[mapJobsID] = @intJobsID
AND		DI.TransactionType = 'D'
AND		DI.[ErrorFlag] IS NULL
AND		PCC.[PersonsCoverageID] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	


/******************************************************************
	 For Changes Only update the CoverageCostChangeDate
******************************************************************/

SET @varLogMsg = 'Update APC Changes Only update the CoverageCostChangeDate'

UPDATE	APC
SET		CoverageBeginDate = PCC.[CoverageBeginDate],
		CoverageChangeDate = PCC.[CoverageChangeDate],
		CoverageEndDate = NULL,
		TerminationAssignmentDate = NULL,
		ProductStartDate = PCC.[ProductStartDate],
		CarrierStartDate = PCC.[CarrierStartDate],
		CarrierTerminationDate = NULL,
		ProdOptCovTerminationDate = NULL,
		CoverageCostChangeDate = DI.[EffectiveDate],
		AssignmentDate = PCC.[AssignmentDate]
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN NextYearPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID		
AND		TransactionType = 'C'
AND		DI.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/******************************************************************
	TD #2859 - Omit changes to D records for those jobs using
	the VWB_Omit_Termination_Changes = 1
******************************************************************/

DECLARE @varVWB_Omit_Termination_Changes varchar(60) 
EXEC sp_mapGetDBRegValue @intEmployersID, 
    @intJobsID, 
    'VWB_Omit_Termination_Changes', 
    @varVWB_Omit_Termination_Changes OUTPUT 
 
IF(ISNULL(@varVWB_Omit_Termination_Changes,'0') = '1')
BEGIN
	/******************************************************************
		 For Deletions Only update the CoverageBeginDate to EffectiveDate + 1 Day
	******************************************************************/

	SET @varLogMsg = 'Update APC Deletions Only update the APC Dates to EffectiveDate + 1 Day'

	UPDATE	APC
	SET		CoverageBeginDate = DateAdd(d,1,DI.[EffectiveDate]),
			CoverageChangeDate = DateAdd(d,1,DI.[EffectiveDate]),
			CoverageEndDate = NULL,
			TerminationAssignmentDate = NULL,
			ProductStartDate = DateAdd(d,1,DI.[EffectiveDate]),
			CarrierStartDate = DateAdd(d,1,DI.[EffectiveDate]),
			CarrierTerminationDate = NULL,
			ProdOptCovTerminationDate = NULL,
			CoverageCostChangeDate = DateAdd(d,1,DI.[EffectiveDate]),
			AssignmentDate = DateAdd(d,1,DI.[EffectiveDate])
	FROM	Persons50 P
			INNER JOIN DataInVWBLife70 DI	
				ON	DI.mapJobsID = P.mapJobsID	
				AND	DI.SocialSecurityNumber = P.SSN
			INNER JOIN NextYearPersonCoverageCampus PCC
				ON	PCC.mapJobsID = DI.mapJobsID
				AND	PCC.PersonsID = P.CampusPersonsID
				AND	PCC.ProductsID = DI.ProductTypePlanCode	
			INNER JOIN AppPersonCoverage50 APC
				ON	APC.mapJobsID = DI.mapJobsID
				AND	APC.CampusPersonsID = P.CampusPersonsID
				AND	APC.ProductsID = DI.ProductTypePlanCode	
			INNER JOIN camProducts PROD
				ON	PROD.EmployersID = PCC.EmployersID
				AND	PROD.ProductsID = PCC.ProductsID
			INNER JOIN camOptions OPT
				ON	OPT.EmployersID = PCC.EmployersID
				AND	OPT.ProductsID = PCC.ProductsID			
				AND	OPT.OptionsID = PCC.OptionsID				
	WHERE	P.[mapJobsID] = @intJobsID		
	AND		TransactionType = 'D'
	AND		DI.[ErrorFlag] IS NULL
	AND		P.[eePersonStatusID] = 14
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
END
ELSE
BEGIN
	/******************************************************************
		 For Deletions Only update the CoverageBeginDate to EffectiveDate + 1 Day
	******************************************************************/

	SET @varLogMsg = 'Update APC Deletions Only update the APC Dates to EffectiveDate + 1 Day'

	UPDATE	APC
	SET		CoverageBeginDate = DateAdd(d,1,DI.[EffectiveDate]),
			CoverageChangeDate = DateAdd(d,1,DI.[EffectiveDate]),
			CoverageEndDate = NULL,
			TerminationAssignmentDate = NULL,
			ProductStartDate = DateAdd(d,1,DI.[EffectiveDate]),
			CarrierStartDate = DateAdd(d,1,DI.[EffectiveDate]),
			CarrierTerminationDate = NULL,
			ProdOptCovTerminationDate = NULL,
			CoverageCostChangeDate = DateAdd(d,1,DI.[EffectiveDate]),
			AssignmentDate = DateAdd(d,1,DI.[EffectiveDate])
	FROM	Persons50 P
			INNER JOIN DataInVWBLife70 DI	
				ON	DI.mapJobsID = P.mapJobsID	
				AND	DI.SocialSecurityNumber = P.SSN
			INNER JOIN NextYearPersonCoverageCampus PCC
				ON	PCC.mapJobsID = DI.mapJobsID
				AND	PCC.PersonsID = P.CampusPersonsID
				AND	PCC.ProductsID = DI.ProductTypePlanCode	
			INNER JOIN AppPersonCoverage50 APC
				ON	APC.mapJobsID = DI.mapJobsID
				AND	APC.CampusPersonsID = P.CampusPersonsID
				AND	APC.ProductsID = DI.ProductTypePlanCode	
			INNER JOIN camProducts PROD
				ON	PROD.EmployersID = PCC.EmployersID
				AND	PROD.ProductsID = PCC.ProductsID
			INNER JOIN camOptions OPT
				ON	OPT.EmployersID = PCC.EmployersID
				AND	OPT.ProductsID = PCC.ProductsID			
				AND	OPT.OptionsID = PCC.OptionsID				
	WHERE	P.[mapJobsID] = @intJobsID		
	AND		TransactionType = 'D'
	AND		DI.[ErrorFlag] IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
END

/******************************************************************
	 For Additions Only update the CoverageBeginDate to EffectiveDate 
******************************************************************/

SET @varLogMsg = 'Update APC Additions Only update the APC Dates to EffectiveDate'

UPDATE	APC
SET		CoverageBeginDate = DI.[EffectiveDate],
		CoverageChangeDate = DI.[EffectiveDate],
		CoverageEndDate = NULL,
		TerminationAssignmentDate = NULL,
		ProductStartDate = DI.[EffectiveDate],
		CarrierStartDate = DI.[EffectiveDate],
		CarrierTerminationDate = NULL,
		ProdOptCovTerminationDate = NULL,
		CoverageCostChangeDate = DI.[EffectiveDate],
		AssignmentDate = DI.[EffectiveDate]
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode	
WHERE	P.[mapJobsID] = @intJobsID		
AND		TransactionType = 'A'
AND		DI.[ErrorFlag] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/******************************************************************
	 END TD #1662 (BAEDI) Logic
******************************************************************/


/******************************************************************
	 Mark Life70 Deductions which should be ignored according to the ISD
******************************************************************/


SET @varLogMsg = 'Mark AppPersonCoverage50 as processed where Coverage Exists but is Opted Out with zero deduction'

UPDATE	APC
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode
		INNER JOIN NextYearPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID
AND		OPT.OptOutFlag = 1
AND		DI.DeductionAmt = 0.00
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	



SET @varLogMsg = 'Mark AppPersonCoverage50 as processed where Deduction Amounts Equal in Campus and in file'

UPDATE	APC
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode
		INNER JOIN NextYearPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID
AND		OPT.OptOutFlag = 0
AND		DI.DeductionAmt / 100 = PCC.[PayPeriodCostPost]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'Mark AppPersonCoverage50 as processed where Deduction Amounts Equal in Campus and in file'

UPDATE	APC
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode
		INNER JOIN NextYearPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID
AND		OPT.OptOutFlag = 0
AND		DI.DeductionAmt / 100 = PCC.[PayPeriodCostPost]
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


	

SET @varLogMsg = 'Mark AppPersonCoverage50 as processed where Deduction Amount = 0 and Coverage record exists in Campus with zero deduction'

UPDATE	APC
SET		ChangeFlag = 'P'
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode
		LEFT JOIN NextYearPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID
AND		DI.DeductionAmt / 100 = 0
AND		PCC.[PayPeriodCostPost] = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	





/******************************************************************
	TD #2900 - VWB_Ignore_Zero_Deduction_Termed_EE = 1 
	Ignore Zero Deduction amount changes when EE is termed
******************************************************************/

DECLARE @varVWB_Ignore_Zero_Deduction_Termed_EE varchar(60) 
EXEC sp_mapGetDBRegValue @intEmployersID, 
    @intJobsID, 
    'VWB_Ignore_Zero_Deduction_Termed_EE', 
    @varVWB_Ignore_Zero_Deduction_Termed_EE OUTPUT 
 
IF(ISNULL(@varVWB_Ignore_Zero_Deduction_Termed_EE,'0') = '1')
BEGIN

	SET @varLogMsg = 'Mark AppPersonCoverage50 as processed where Deduction Amount = 0 and EE is not Active'

	UPDATE	APC
	SET		ChangeFlag = 'P'
	FROM	Persons50 P
			INNER JOIN DataInVWBLife70 DI	
				ON	DI.mapJobsID = P.mapJobsID	
				AND	DI.SocialSecurityNumber = P.SSN
			INNER JOIN NextYearPersonCoverageCampus PCC
				ON	PCC.mapJobsID = DI.mapJobsID
				AND	PCC.PersonsID = P.CampusPersonsID
				AND	PCC.ProductsID = DI.ProductTypePlanCode	
			INNER JOIN AppPersonCoverage50 APC
				ON	APC.mapJobsID = DI.mapJobsID
				AND	APC.CampusPersonsID = P.CampusPersonsID
				AND	APC.ProductsID = DI.ProductTypePlanCode	
	WHERE	P.[mapJobsID] = @intJobsID		
	AND		TransactionType = 'D'
	AND		DI.[ErrorFlag] IS NULL
	AND		P.[eePersonStatusID] not in (14)
	AND		DI.DeductionAmt = 0.0
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

END


/******************************************************************
	TD #3081 - VWB_Ignore_Deduction_Range = (range +/- to ignore difference in deduction amount) 
	
******************************************************************/

DECLARE @varVWB_Ignore_Deduction_Range varchar(60) 
DECLARE @decVWB_Ignore_Deduction_Range decimal(18,4)

EXEC sp_mapGetDBRegValue @intEmployersID, 
    @intJobsID, 
    'VWB_Ignore_Deduction_Range', 
    @varVWB_Ignore_Deduction_Range OUTPUT 
 
IF(ISNULL(@varVWB_Ignore_Deduction_Range,'') != '')
BEGIN

	SET @varLogMsg = 'Mark AppPersonCoverage50 as processed where Deduction Amount changed by +/- $' + @varVWB_Ignore_Deduction_Range 

	SET @decVWB_Ignore_Deduction_Range = CAST(@varVWB_Ignore_Deduction_Range as decimal(18,4)) * 100
	
	UPDATE	APC
	SET		ChangeFlag = 'P'
	FROM	Persons50 P
			INNER JOIN DataInVWBLife70 DI	
				ON	DI.mapJobsID = P.mapJobsID	
				AND	DI.SocialSecurityNumber = P.SSN
			INNER JOIN PersonCoverageCampus PCC
				ON	PCC.mapJobsID = DI.mapJobsID
				AND	PCC.PersonsID = P.CampusPersonsID
				AND	PCC.ProductsID = DI.ProductTypePlanCode	
			INNER JOIN AppPersonCoverage50 APC
				ON	APC.mapJobsID = DI.mapJobsID
				AND	APC.CampusPersonsID = P.CampusPersonsID
				AND	APC.ProductsID = DI.ProductTypePlanCode	
	WHERE	P.[mapJobsID] = @intJobsID		
	AND		TransactionType = 'C'
	AND		DI.[ErrorFlag] IS NULL
	AND		DI.DeductionAmt Between (PCC.[PayPeriodCostPost]*100-@decVWB_Ignore_Deduction_Range) AND (PCC.[PayPeriodCostPost]*100+@decVWB_Ignore_Deduction_Range)
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

END


SET @varLogMsg = 'Set AppPersonCoverage50 MonthlyCost fields to zero if PayPeriodCostPost is zero'

UPDATE	APC
SET		[MonthlyCostPost] = 0.00,
		[MonthlyPremium] = 0.00
FROM	AppPersonCoverage50 APC
WHERE	APC.[mapJobsID] = @intJobsID
AND		APC.[PayPeriodCostPost] = 0.00
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	
SET @varLogMsg = 'Set AppPersonCoverage50 MonthlyCost fields to zero if PayPeriodCostPost is zero'

UPDATE	APC
SET		[MonthlyCostPost] = 0.00,
		[MonthlyPremium] = 0.00
FROM	AppPersonCoverage50 APC
WHERE	APC.[mapJobsID] = @intJobsID
AND		APC.[PayPeriodCostPost] = 0.00
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


SET @varLogMsg = 'Set CoverageBeginDate to Campus CoverageBegin date for DeductionAmount Changes'

UPDATE	APC
SET		CoverageBeginDate = PCC.[CoverageBeginDate],
		ProductStartDate = PCC.[ProductStartDate],
		CarrierStartDate = PCC.[CarrierStartDate]
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode
		INNER JOIN NextYearPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID
AND		DI.DeductionAmt / 100 != PCC.PayPeriodCostPre
AND		OPT.OptOutFlag = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
	
/*************************************
REMOVED
	For EE with Future effective coverage AND a new Opt out:
	Add a record to the AppPersonCoverage50 table to cancel the future effective coverage
	as an OptOut.  Use SaveOrder + 1
*************************************/

/*
INSERT 	INTO AppPersonCoverage50

SELECT	@intEmployersID AS mapEmployersID,
		@intJobsID AS mapJobsID,
		APC.[mapFileLoadLogID] AS mapFileLoadLogID,		
		Null AS AppPersonRecordID,
		APC.PersonsCoverageID AS PersonsCoverageID,
		PCC.PersonsCoverageID AS CampusPersonsCoverageID,
		P.PersonsID AS PersonsID,
		P.CampusPersonsID,
		PCC.ProductsID AS ProductsID,
		APC.OptionsID AS OptionsID,
		PCC.EmployersID AS EmployersID,
		PCC.eeCoverageLevelsID  AS eeCoverageLevelsID,
		PCC.CoverageBeginDate AS CoverageBeginDate,
		PCC.CoverageChangeDate AS CoverageChangeDate,
		NULL AS CoverageEndDate,
		NULL AS [TerminationAssignmentDate],
		PCC.ProductStartDate AS ProductStartDate,
		PCC.CarrierStartDate AS CarrierStartDate,
		NULL AS CarrierTerminationDate,
		PCC.ProdOptCovTerminationDate AS ProdOptCovTerminationDate,
		PCC.CoverageCostChangeDate AS CoverageCostChangeDate,
		PCC.PseudoSSN AS PseudoSSN,
		PCC.eeElectionTypeID AS eeElectionTypeID,						-- HTB Default for now
		35 AS eeEventID,							-- HTB Default for now
		GETDATE() AS EventDate,
		PCC.PCPName1 AS PCPName1,
		PCC.PCPName2 AS PCPName2,
		PCC.[EstPCP1Patient] AS [EstPCP1Patient],
		PCC.[EstPCP2Patient] AS [EstPCP2Patient],
		PCC.[AssignmentDate] AS [AssignmentDate],
		0 AS GoalAmount,
		0 AS PayPeriodCostPre,
		0 AS PayPeriodCostPost,
		0 AS MonthlyCostPre,
		0 AS MonthlyCostPost,
		0 AS MonthlyPremium,
		0 AS Volume,
		PCC.EmployerKey AS EmployerKey,
		1 AS eeApprovalFlagID,
		'-99' AS ApprovedBy,
		GETDATE() AS ApprovalDate,
		Null AS RejectionReason,
		Null AS ProofDocument,
		Null AS ProofSubmissionDate,
		Null AS ProofRequiredDate,
		0 AS Rate,
		0 AS [RatePer],
		0 AS PendingFlag,
		(APC.SaveOrder + 1) AS SaveOrder,
		PCC.TaxFlag AS TaxFlag,
		PCC.[BillingCode] AS [BillingCode],
		Null AS [ReasonID],
		Null AS [ReasonText],
		NULL AS [PriorCoverageMonth],
		GETDATE() AS DataChangeDate,
		PCC.AuditLogonID AS AuditLogonID,
		'S' AS ChangeFlag
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode
		INNER JOIN PersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID
AND		OPT.OptOutFlag = 0
AND		DI.[TransactionType] = 'D'
AND		PCC.CoverageBeginDate > getdate()
*/

/*************************************
	For EE with Future effective coverage AND a new Opt out:
	Cancel the future effective coverage by setting the eeApprovalFlag = 4
	and set Reason Text to indicate Mapper denied the coverage per the H02 interface
	
	This will prevent future effective coverage from being added at a later date after coverage
	has been ended by the EE
*************************************/

SET @varLogMsg = 'Reject future effective coverage for opt-outs'

DECLARE @varSQL as varchar(8000)
DECLARE @intTotal as int
DECLARE @intCount as int
DECLARE @intAPC as int
DECLARE @intServerAddressID as int

SELECT 	@intServerAddressID = DestServerAddressID
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

SET @intCount = 0

CREATE Table #APC
(
	RecordID int Identity(1,1),
	AppPersonRecordID int
)

INSERT INTO #APC (AppPersonRecordID)
SELECT PCC.AppPersonRecordID
FROM	Persons50 P
		INNER JOIN DataInVWBLife70 DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SocialSecurityNumber = P.SSN
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode
		INNER JOIN AppPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = DI.ProductTypePlanCode	
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = PCC.EmployersID
			AND	PROD.ProductsID = PCC.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID				
WHERE	P.[mapJobsID] = @intJobsID
AND		OPT.OptOutFlag = 0
AND		DI.[TransactionType] = 'D'
AND		PCC.CoverageBeginDate > getdate()
AND		PCC.eeApprovalFlagID != 4


SELECT @intTotal = Count(*)
FROM #APC

WHILE (@intCount < @intTotal)
BEGIN

	SET @intCount = @intCount + 1
	
	SELECT @intAPC = AppPersonRecordID
	FROM #APC
	WHERE RecordID = @intCount
	
	SET @varSQL = ' UPDATE APC	SET AuditLogonID = -99, eeApprovalFlagID = 4, RejectionReason = ''Mapper H02 Interface'' From AppPersonCoverage APC WHERE AppPersonRecordID = ' + Cast(@intAPC as varchar)
	
	INSERT INTO mapExecuteStatements 
	(
		mapEmployersID,
		mapJobsID,
		mapServerAddressesID,
		ProcessOrder,
		GroupID,
		SQL,
		Completed
	)
	SELECT 
		@intEmployersID,
		@intJobsID,
		@intServerAddressID,
		-1,
		NULL,
		@varSQL,
		0
	
	

END

DROP TABLE #APC

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/********************************
	Do not Process Any records errored out
********************************/
SET @varLogMsg = 'Do not Process Any records errored out'


UPDATE 	APC
SET		[ChangeFlag] = 'E'
FROM 	DataInVWBLife70 DI
		INNER JOIN Persons50 P
			ON P.mapJobsID = DI.[mapJobsID]
			AND P.SSN = DI.[SocialSecurityNumber] 
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = DI.ProductTypePlanCode
WHERE	APC.[mapJobsID] = @intJobsID
AND		DI.[ErrorFlag] IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/********************************
	Set DeductionAmt to proper value for error #50051
********************************/
SET @varLogMsg = 'Set DeductionAmt to proper value for error #50051'


UPDATE 	ADI
SET		[DeductionAmt] = Cast((DI.[DeductionAmt] / 100) as decimal(18,2))
FROM 	DataInVWBLife70 DI
		INNER JOIN ArchiveDataInVWBLife70 ADI
			ON 		ADI.[mapJobsID] = 	DI.[mapJobsID]
			AND		ADI.[RecordID]	=	DI.[RecordID] 
WHERE	DI.[mapJobsID] = @intJobsID
AND		ISNULL(DI.[ErrorFlag],'') = '50051'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


RETURN


ERRORHANDLER:
	DROP TABLE #tError


	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Updating HireDate.'
			WHEN 2 	THEN 'Error There was a Problem Updating AdjustedHireDate.'
			WHEN 3 	THEN 'Error There was a Problem Updating LocationChangeDate.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
