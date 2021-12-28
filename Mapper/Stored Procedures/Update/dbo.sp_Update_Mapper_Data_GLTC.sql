CREATE PROCEDURE stage.sp_Update_Mapper_Data_GLTC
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

Authors	:	Gopala				Created		09/17/2007

History:	Gopala				Modified	12/07/2007
								Corrected logic for CoverageBeginDate	TD #2681
								and CoverageEndDate for Coverage 
								terminations.
								
			Richard W Collins	Modified	02/12/2008	TD #2860 (BAEDI)
								Added registry key to freeze updates for termination
								records on employment termination per Mohawk/Dal-Tile
											
Notes:		

Sample:

exec 		sp_Update_Mapper_Data_GLTC 105, 1094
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
	
	SET @intEmployersID 		= 105
	SET @intJobsID 				= 1094
*/

SET	@intEncounteredError = 0

DECLARE @varLogMsg				varchar(200)
DECLARE @varStoredProc			varchar(50)



SET @varStoredProc = 'sp_Update_Mapper_Data_GLTC'

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT


/******************************************************************
	 Check to see if GLTC coverage already exists for A (Add). 
	 If so, change it to a 'C' (Change)
******************************************************************/
SET @varLogMsg = 'Change Action Code from A to C'

UPDATE	DI
SET		[ActionCode] = 'C'
FROM	DataInGLTC AS DI 
INNER JOIN	BAFFInEmployees AS BAFFEM 
			ON 	BAFFEM.mapJobsID = DI.mapJobsID
			AND BAFFEM.SSN = DI.SSN
INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
			ON 	BAFFEM.mapJobsID = BAFFEC.mapJobsID
			AND BAFFEM.PersonsID = BAFFEC.PersonsID
INNER JOIN	PersonCoverageCampus AS PCC
			ON  PCC.mapJobsID = BAFFEC.mapJobsID
			AND PCC.PersonsID = BAFFEC.PersonsID
			AND	PCC.ProductsID = BAFFEC.ProductsID
WHERE	DI.[mapJobsID] = @intJobsID
			AND DI.ActionCode IN ('A')


/******************************************************************
	 Check to see if GLTC coverage exists for C (Change). 
	 If not, change it to a 'A' (Add)
******************************************************************/
SET @varLogMsg = 'Change Action Code from C to A'

UPDATE	DI
SET		[ActionCode] = 'A'
FROM	DataInGLTC AS DI 
INNER JOIN	BAFFInEmployees AS BAFFEM 
			ON 	BAFFEM.mapJobsID = DI.mapJobsID
			AND BAFFEM.SSN = DI.SSN
INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
			ON 	BAFFEM.mapJobsID = BAFFEC.mapJobsID
			AND BAFFEM.PersonsID = BAFFEC.PersonsID
LEFT JOIN	PersonCoverageCampus AS PCC
			ON  PCC.mapJobsID = BAFFEC.mapJobsID
			AND PCC.PersonsID = BAFFEC.PersonsID
			AND	PCC.ProductsID = BAFFEC.ProductsID
WHERE	DI.[mapJobsID] = @intJobsID
			AND DI.ActionCode IN ('C')
			AND PCC.PersonsID is NULL


/******************************************************************
	 Add new GLTC Coverage - A
******************************************************************/
SET @varLogMsg = 'Add new GLTC Coverage - A'

UPDATE	APC
SET		--[PayPeriodCostPost]	=	ISNULL((cast(DI.[PayPeriodCost] as decimal(18,2)) / 100),0),
		[CoverageBeginDate] = DI.[HeaderDate],
		[CoverageChangeDate] = DI.[HeaderDate],
		[CoverageCostChangeDate] = DI.[HeaderDate],
		[AssignmentDate] = DI.[HeaderDate]
FROM	AppPersonCoverage50 APC
INNER JOIN	BAFFInEmployeeCoverage AS BAFFEC
			ON 	APC.mapJobsID = BAFFEC.mapJobsID
			AND APC.CampusPersonsID = BAFFEC.PersonsID
INNER JOIN	BAFFInEmployees AS BAFFEM 
			ON  APC.mapJobsID = BAFFEM.mapJobsID
			AND APC.CampusPersonsID = BAFFEM.PersonsID
INNER JOIN	DataInGLTC AS DI 
			ON 	APC.mapJobsID = DI.mapJobsID
			AND BAFFEM.SSN = DI.SSN
			AND DI.ActionCode IN ('A')
WHERE	APC.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	



/******************************************************************
	 Change in deduction amount - C
******************************************************************/
SET @varLogMsg = 'Change in deduction amount - C'

UPDATE	APC
SET		--[PayPeriodCostPost]	=	ISNULL((cast(DI.[PayPeriodCost] as decimal(18,2)) / 100),0),
		[CoverageBeginDate] = PCC.[CoverageBeginDate],
		[CoverageChangeDate] = DI.[HeaderDate],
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
INNER JOIN	DataInGLTC AS DI 
			ON 	APC.mapJobsID = DI.mapJobsID
			AND BAFFEM.SSN = DI.SSN
			AND DI.ActionCode IN ('C')
WHERE	APC.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	


/******************************************************************
	TD #2860 - Omit changes to D records for those jobs using
	the GLTC_Omit_Termination_Changes = 1
******************************************************************/

DECLARE @varGLTC_Omit_Termination_Changes varchar(60)  
EXEC sp_mapGetDBRegValue @intEmployersID,   
    @intJobsID,   
    'GLTC_Omit_Termination_Changes',     
    @varGLTC_Omit_Termination_Changes OUTPUT 
   
IF(ISNULL(@varGLTC_Omit_Termination_Changes,'0') = '1')
BEGIN
   
	/******************************************************************
		 Change in deduction amount - T
	******************************************************************/
	SET @varLogMsg = 'Change Deduction Amount for terms except for Active EE'

	UPDATE	APC
	SET		[OptionsID]	= O.[OptionsID],
	--TD #2681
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
	INNER JOIN 	PersonsCampus P
				ON	P.mapJobsID = BAFFEM.mapJobsID
				AND	P.PersonsID = APC.CampusPersonsID
	INNER JOIN	PersonCoverageCampus AS PCC
				ON  PCC.mapJobsID = BAFFEC.mapJobsID
				AND PCC.PersonsID = BAFFEC.PersonsID
				AND	PCC.ProductsID = BAFFEC.ProductsID
	INNER JOIN	DataInGLTC AS DI 
				ON 	APC.mapJobsID = DI.mapJobsID
				AND BAFFEM.SSN = DI.SSN
				AND DI.ActionCode = 'T'
	INNER JOIN camOptions as O
				ON APC.mapEmployersID = O.EmployersID
				AND APC.ProductsID = O.ProductsID
				AND O.OptOutFlag = 1
	WHERE	APC.[mapJobsID] = @intJobsID
	AND		P.[eePersonStatusID] = 14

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
	INNER JOIN	DataInGLTC AS DI 
				ON 	APC.mapJobsID = DI.mapJobsID
				AND BAFFEM.SSN = DI.SSN
				AND DI.ActionCode = 'T'
	WHERE	APC.[mapJobsID] = @intJobsID
	AND		P.[eePersonStatusID] IN (1,13) --Terminated

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	
END
ELSE
BEGIN
	/******************************************************************
		 Change in deduction amount - T
	******************************************************************/
	SET @varLogMsg = 'Change Deduction Amount for terms'

	UPDATE	APC
	SET		[OptionsID]	= O.[OptionsID],
	--TD #2681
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
	INNER JOIN	DataInGLTC AS DI 
				ON 	APC.mapJobsID = DI.mapJobsID
				AND BAFFEM.SSN = DI.SSN
				AND DI.ActionCode = 'T'
	INNER JOIN camOptions as O
				ON APC.mapEmployersID = O.EmployersID
				AND APC.ProductsID = O.ProductsID
				AND O.OptOutFlag = 1
	WHERE	APC.[mapJobsID] = @intJobsID

END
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
		INNER JOIN DataInGLTC DI	
			ON	DI.mapJobsID = P.mapJobsID	
			AND	DI.SSN = P.SSN
		INNER JOIN carGLTC car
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
AND		DI.[ActionCode] = 'T'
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
	
	SET @varSQL = ' UPDATE APC	SET AuditLogonID = -99, eeApprovalFlagID = 4, RejectionReason = ''Mapper H03 Interface'' From AppPersonCoverage APC WHERE AppPersonRecordID = ' + Cast(@intAPC as varchar)
	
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
