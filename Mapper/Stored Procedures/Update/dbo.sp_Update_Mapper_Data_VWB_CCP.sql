   
   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Update_Mapper_Data_VWB_CCP]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Update_Mapper_Data_VWB_CCP]
GO



CREATE PROCEDURE [dbo].[sp_Update_Mapper_Data_VWB_CCP]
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

Authors	:	Richard W Collins		Created		11/08/2006

History:	

Notes:		

Sample:

exec 		sp_Update_Mapper_Data_VWB_CCP 80, 966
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
	
	SET @intEmployersID 		= 80
	SET @intJobsID 				= 966
*/

SET	@intEncounteredError = 0

DECLARE @varLogMsg				varchar(200)
DECLARE @varStoredProc			varchar(50)



SET @varStoredProc = 'sp_Update_Mapper_Data_VWB_CCP'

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
	 Mark Life70 Deductions which should be ignored according to the ISD
******************************************************************/
/*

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
		LEFT JOIN PersonCoverageCampus PCC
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
AND		DI.DeductionAmt / 100 != PCC.PayPeriodCostPre
AND		OPT.OptOutFlag = 0
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

*/


/*************************************
	For EE with Future effective coverage AND a new Opt out:
	Cancel the future effective coverage by setting the eeApprovalFlag = 4
	and set Reason Text to indicate Mapper denied the coverage per the H02 interface
	
	This will prevent future effective coverage from being added at a later date after coverage
	has been ended by the EE
*************************************/

/*

SET @varLogMsg = 'Reject future effective coverage for opt-outs'

DECLARE @varSQL as varchar(8000)
DECLARE @intTotal as int
DECLARE @intCount as int
DECLARE @intAPC as int
DECLARE @intServerAddressID as int

SELECT 	@intServerAddressID = SourceServerAddressID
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

*/
/********************************
	Do not Process Any records errored out
********************************/
/*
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
*/

RETURN


ERRORHANDLER:
	DROP TABLE #tError


	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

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

GO

