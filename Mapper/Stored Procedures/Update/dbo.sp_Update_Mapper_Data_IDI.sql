CREATE PROCEDURE stage.sp_Update_Mapper_Data_IDI
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS


/******************************************************************
Purpose :	This Proc will do the final data prep for loading IDI coverages
			for a given client

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala				Created		02/05/2008

History:	

Notes:		

Sample:

exec 		sp_Update_Mapper_Data_IDI 111, 1176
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
	
	SET @intEmployersID 		= 111
	SET @intJobsID 				= 1176
*/

SET	@intEncounteredError = 0

DECLARE @varLogMsg				varchar(200)
DECLARE @varStoredProc			varchar(50)



SET @varStoredProc = 'sp_Update_Mapper_Data_IDI'

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT


/******************************************************************
	 Check to see if IDI coverage already exists for N (New). 
	 If so, change it to a 'C' (Change)
******************************************************************/
SET @varLogMsg = 'Change Action Code from N to C'

UPDATE	DI
SET		[RecordIndicator] = 'C'
FROM	DataInIDIDeduction AS DI 
INNER JOIN	BAFFInEmployees AS BAFFEM 
			ON 	BAFFEM.mapJobsID = DI.mapJobsID
			AND BAFFEM.SSN = DI.EmployeeSSN
INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
			ON 	BAFFEM.mapJobsID = BAFFEC.mapJobsID
			AND BAFFEM.PersonsID = BAFFEC.PersonsID
INNER JOIN	PersonCoverageCampus AS PCC
			ON  PCC.mapJobsID = BAFFEC.mapJobsID
			AND PCC.PersonsID = BAFFEC.PersonsID
			AND	PCC.ProductsID = BAFFEC.ProductsID
WHERE	DI.[mapJobsID] = @intJobsID
			AND DI.RecordIndicator IN ('N')


/******************************************************************
	 Check to see if IDI coverage exists for C (Change). 
	 If not, change it to a 'N' (New)
******************************************************************/
SET @varLogMsg = 'Change Action Code from C to N'

UPDATE	DI
SET		[RecordIndicator] = 'N'
FROM	DataInIDIDeduction AS DI 
INNER JOIN	BAFFInEmployees AS BAFFEM 
			ON 	BAFFEM.mapJobsID = DI.mapJobsID
			AND BAFFEM.SSN = DI.EmployeeSSN
INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
			ON 	BAFFEM.mapJobsID = BAFFEC.mapJobsID
			AND BAFFEM.PersonsID = BAFFEC.PersonsID
LEFT JOIN	PersonCoverageCampus AS PCC
			ON  PCC.mapJobsID = BAFFEC.mapJobsID
			AND PCC.PersonsID = BAFFEC.PersonsID
			AND	PCC.ProductsID = BAFFEC.ProductsID
WHERE	DI.[mapJobsID] = @intJobsID
			AND DI.RecordIndicator IN ('C')
			AND PCC.PersonsID is NULL


/******************************************************************
	 Add new IDI Coverage - N
******************************************************************/
SET @varLogMsg = 'Add new IDI Coverage - N'

UPDATE	APC
SET		[PayPeriodCostPost]			=	ISNULL((cast(DI.[TermPremium] as decimal(18,2)) / 100),0),
		[MonthlyCostPost]			=	ISNULL((cast(DI.[TermPremium] as decimal(18,2)) / 100),0),
		[MonthlyPremium]			=	ISNULL((cast(DI.[TermPremium] as decimal(18,2)) / 100),0),
		[CoverageBeginDate] 		= 	DI.[PolicyEffectiveDate],
		[CoverageChangeDate] 		= 	DI.[PolicyEffectiveDate],
		[CoverageCostChangeDate] 	= 	DI.[PolicyEffectiveDate],
		[AssignmentDate] 			= 	DI.[PolicyEffectiveDate]
FROM	AppPersonCoverage50 APC
INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
			ON 	APC.mapJobsID = BAFFEC.mapJobsID
			AND APC.CampusPersonsID = BAFFEC.PersonsID
INNER JOIN	BAFFInEmployees AS BAFFEM 
			ON  APC.mapJobsID = BAFFEM.mapJobsID
			AND APC.CampusPersonsID = BAFFEM.PersonsID
INNER JOIN	DataInIDIDeduction AS DI 
			ON 	APC.mapJobsID = DI.mapJobsID
			AND BAFFEM.SSN = DI.EmployeeSSN
			AND DI.RecordIndicator IN ('N')
WHERE	APC.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



/******************************************************************
	 Change in deduction amount - C
******************************************************************/
SET @varLogMsg = 'Change in deduction amount - C'

UPDATE	APC
SET		[PayPeriodCostPost]			=	ISNULL((cast(DI.[TermPremium] as decimal(18,2)) / 100),0),
		[MonthlyCostPost]			=	ISNULL((cast(DI.[TermPremium] as decimal(18,2)) / 100),0),
		[MonthlyPremium]			=	ISNULL((cast(DI.[TermPremium] as decimal(18,2)) / 100),0),
		[CoverageBeginDate] 		=	PCC.[CoverageBeginDate],
		[AssignmentDate] 			= 	DI.[DeleteChangeEffectiveDate],
		[CoverageChangeDate] 		= 	DI.[DeleteChangeEffectiveDate],
		[CoverageCostChangeDate] 	= 	DI.[DeleteChangeEffectiveDate]
FROM	AppPersonCoverage50 APC
INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
			ON 	APC.mapJobsID = BAFFEC.mapJobsID
			AND APC.CampusPersonsID = BAFFEC.PersonsID
INNER JOIN	BAFFInEmployees AS BAFFEM 
			ON  APC.mapJobsID = BAFFEM.mapJobsID
			AND APC.CampusPersonsID = BAFFEM.PersonsID
INNER JOIN	PersonCoverageCampus AS PCC
			ON  PCC.mapJobsID = BAFFEC.mapJobsID
			AND PCC.PersonsID = BAFFEC.PersonsID
			AND	PCC.ProductsID = BAFFEC.ProductsID
INNER JOIN	DataInIDIDeduction AS DI 
			ON 	APC.mapJobsID = DI.mapJobsID
			AND BAFFEM.SSN = DI.EmployeeSSN
			AND DI.RecordIndicator IN ('C')
WHERE	APC.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



/******************************************************************
	Omit changes to L records for those jobs using
	the IDI_Omit_Termination_Changes = 1
******************************************************************/

DECLARE @varIDI_Omit_Termination_Changes varchar(60)  
EXEC sp_mapGetDBRegValue @intEmployersID,   
    @intJobsID,   
    'IDI_Omit_Termination_Changes',     
    @varIDI_Omit_Termination_Changes OUTPUT 
   
IF(ISNULL(@varIDI_Omit_Termination_Changes,'0') = '1')
BEGIN
   
	/******************************************************************
		 Change in deduction amount - L
	******************************************************************/
	SET @varLogMsg = 'Change Deduction Amount for opt outs'

	UPDATE	APC
	SET		[OptionsID]					= O.[OptionsID],
			[CoverageBeginDate] 		= DI.[DeleteChangeEffectiveDate],
			[CoverageChangeDate] 		= DI.[DeleteChangeEffectiveDate],
			[CoverageEndDate] 			= NULL,
			[CoverageCostChangeDate] 	= DI.[DeleteChangeEffectiveDate]
	FROM	AppPersonCoverage50 APC
	INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
				ON 	APC.mapJobsID = BAFFEC.mapJobsID
				AND APC.CampusPersonsID = BAFFEC.PersonsID
	INNER JOIN	BAFFInEmployees AS BAFFEM 
				ON  APC.mapJobsID = BAFFEM.mapJobsID
				AND APC.CampusPersonsID = BAFFEM.PersonsID
	INNER JOIN	PersonsCampus AS PC
				ON  PC.mapJobsID = BAFFEC.mapJobsID
				AND PC.PersonsID = BAFFEC.PersonsID
				AND	PC.eePersonStatusID	=	'14'
	INNER JOIN	PersonCoverageCampus AS PCC
				ON  PCC.mapJobsID = BAFFEC.mapJobsID
				AND PCC.PersonsID = BAFFEC.PersonsID
				AND	PCC.ProductsID = BAFFEC.ProductsID
	INNER JOIN	DataInIDIDeduction AS DI 
				ON 	APC.mapJobsID = DI.mapJobsID
				AND BAFFEM.SSN = DI.EmployeeSSN
				AND DI.RecordIndicator = 'L'
	INNER JOIN camOptions as O
				ON 	APC.mapEmployersID = O.EmployersID
				AND APC.ProductsID = O.ProductsID
				AND O.OptOutFlag = 1
	WHERE	APC.[mapJobsID] = @intJobsID
	AND		PC.[eePersonStatusID] = 14

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

	-- If person is terminated, do not send their coverage record to campus
	UPDATE	APC
	SET		[ChangeFlag] = 'P'
	FROM	AppPersonCoverage50 APC
	INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
				ON 	APC.mapJobsID = BAFFEC.mapJobsID
				AND APC.CampusPersonsID = BAFFEC.PersonsID
	INNER JOIN	BAFFInEmployees AS BAFFEM 
				ON  APC.mapJobsID = BAFFEM.mapJobsID
				AND APC.CampusPersonsID = BAFFEM.PersonsID
	INNER JOIN 	PersonsCampus P
				ON	P.mapJobsID = BAFFEM.mapJobsID
				AND	P.PersonsID = APC.CampusPersonsID
	INNER JOIN	DataInIDIDeduction AS DI 
				ON 	APC.mapJobsID = DI.mapJobsID
				AND BAFFEM.SSN = DI.EmployeeSSN
				AND DI.RecordIndicator = 'L'
	WHERE	APC.[mapJobsID] = @intJobsID
	AND		P.[eePersonStatusID] IN (1,13) --Terminated

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
END
ELSE
BEGIN
	/******************************************************************
		 Change in deduction amount - L
	******************************************************************/
	SET @varLogMsg = 'Change Deduction Amount for terms'

	UPDATE	APC
	SET		[OptionsID]	= O.[OptionsID],
			[CoverageBeginDate] = DI.[DeleteChangeEffectiveDate],
			[CoverageChangeDate] = DI.[DeleteChangeEffectiveDate],
			[CoverageEndDate] = NULL,
			[CoverageCostChangeDate] = DI.[DeleteChangeEffectiveDate]
	FROM	AppPersonCoverage50 APC
	INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
				ON 	APC.mapJobsID = BAFFEC.mapJobsID
				AND APC.CampusPersonsID = BAFFEC.PersonsID
	INNER JOIN	BAFFInEmployees AS BAFFEM 
				ON  APC.mapJobsID = BAFFEM.mapJobsID
				AND APC.CampusPersonsID = BAFFEM.PersonsID
	INNER JOIN	PersonCoverageCampus AS PCC
				ON  PCC.mapJobsID = BAFFEC.mapJobsID
				AND PCC.PersonsID = BAFFEC.PersonsID
				AND	PCC.ProductsID = BAFFEC.ProductsID
	INNER JOIN	DataInIDIDeduction AS DI 
				ON 	APC.mapJobsID = DI.mapJobsID
				AND BAFFEM.SSN = DI.EmployeeSSN
				AND DI.RecordIndicator = 'L'
	INNER JOIN camOptions as O
				ON APC.mapEmployersID = O.EmployersID
				AND APC.ProductsID = O.ProductsID
				AND O.OptOutFlag = 1
	WHERE	APC.[mapJobsID] = @intJobsID

END

/******************************************************************
	 Change in deduction amount - L
******************************************************************/
/*
SET @varLogMsg = 'Change Deduction Amount for terms'

UPDATE	APC
SET		[OptionsID]	= O.[OptionsID],
		[CoverageBeginDate] = DI.[HeaderDate],
		[CoverageChangeDate] = DI.[HeaderDate],
		[CoverageEndDate] = NULL,
		[CoverageCostChangeDate] = DI.[HeaderDate]
--		[AssignmentDate] = DI.[HeaderDate]
FROM	AppPersonCoverage50 APC
INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
			ON 	APC.mapJobsID = BAFFEC.mapJobsID
			AND APC.CampusPersonsID = BAFFEC.PersonsID
INNER JOIN	BAFFInEmployees AS BAFFEM 
			ON  APC.mapJobsID = BAFFEM.mapJobsID
			AND APC.CampusPersonsID = BAFFEM.PersonsID
INNER JOIN	PersonCoverageCampus AS PCC
			ON  PCC.mapJobsID = BAFFEC.mapJobsID
			AND PCC.PersonsID = BAFFEC.PersonsID
			AND	PCC.ProductsID = BAFFEC.ProductsID
INNER JOIN	DataInIDIDeduction AS DI 
			ON 	APC.mapJobsID = DI.mapJobsID
			AND BAFFEM.SSN = DI.SSN
			AND DI.RecordIndicator = 'L'
INNER JOIN camOptions as O
			ON APC.mapEmployersID = O.EmployersID
			AND APC.ProductsID = O.ProductsID
			AND O.OptOutFlag = 1
WHERE	APC.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
*/
/******************************************************************
	 Mark AppPersonCoverage 50 table as processed if No change in 
	 Amount or Options.
******************************************************************/

SET @varLogMsg = 'Mark AppPersonCoverage50 table - AppPersonCoverage50'

UPDATE 	X
SET		[ChangeFlag] = 'P'
FROM	AppPersonCoverage50 X
INNER JOIN	PersonCoverageCampus AS PCC
			ON  PCC.mapJobsID = X.mapJobsID
			AND PCC.PersonsID = X.CampusPersonsID
			AND	PCC.ProductsID = X.ProductsID
			AND	PCC.OptionsID = X.OptionsID
			AND PCC.PayPeriodCostPost = X.PayPeriodCostPost
WHERE	X.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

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

/*************************************
	For EE with Future effective coverage AND a new Opt out:
	Cancel the future effective coverage by setting the eeApprovalFlag = 4
	and set Reason Text to indicate Mapper denied the coverage per the H03 interface
	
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
		INNER JOIN DataInIDIDeduction DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.EmployeeSSN = P.SSN
		INNER JOIN carIDI car
			ON	P.mapJobsID = car.mapJobsID
		INNER JOIN camProducts PROD
			ON	PROD.EmployersID = DI.mapEmployersID
			AND	PROD.EmployerKey = car.ProductBAFFCode
		INNER JOIN AppPersonCoverage50 APC
			ON	APC.mapJobsID = DI.mapJobsID
			AND	APC.CampusPersonsID = P.CampusPersonsID
			AND	APC.ProductsID = PROD.ProductsID
		INNER JOIN AppPersonCoverageCampus PCC
			ON	PCC.mapJobsID = DI.mapJobsID
			AND	PCC.PersonsID = P.CampusPersonsID
			AND	PCC.ProductsID = PROD.ProductsID
		INNER JOIN camOptions OPT
			ON	OPT.EmployersID = PCC.EmployersID
			AND	OPT.ProductsID = PCC.ProductsID			
			AND	OPT.OptionsID = PCC.OptionsID	
WHERE	P.[mapJobsID] = @intJobsID
AND		OPT.OptOutFlag = 0
AND		DI.[RecordIndicator] = 'L'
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
	
	SET @varSQL = ' UPDATE APC	SET AuditLogonID = -99, eeApprovalFlagID = 4, RejectionReason = ''Mapper V02 Interface'' From AppPersonCoverage APC WHERE AppPersonRecordID = ' + Cast(@intAPC as varchar)
	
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
