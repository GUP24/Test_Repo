
CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_CoPERA_C04_Campera_Coverage_Import]
	(  
		@intClientID  		as int,   
		@intJobID    		as int,   
		@intSystemID   		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This proc will map BAFF EM data to the bSwift import spec 

Inputs  :   ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall			09/06/2012

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_bSwift_CoPERA_C04_Campera_Coverage_Import'


SET	@varLogMsg	= 'Update PC - No PendingCoverageFlag'

UPDATE	MC
SET		getdate()
		,ME.mapJobID
		,ME.mapClientID
		,ME.mapJobRunLogID
		,NULL
		,NULL
		,NULL                                                       -- PersonsCoverageID
		,PC.PersonsID                                               -- PersonsID
		,CASE                                                       -- ProductsID
			WHEN MC.PlanID = 77661 THEN 1245
			WHEN MC.PlanID = 77662 THEN 1245
			WHEN MC.PlanID = 77663 THEN 1245
			WHEN MC.PlanID = 77664 THEN 1245
			WHEN MC.PlanID = 77666 THEN 1250
			WHEN MC.PlanID = 77667 THEN 1251
			WHEN MC.PlanID = 77668 THEN 2635
			WHEN MC.PlanID = 77669 THEN 2636
			else 1
			END
		,CASE                                                       -- OptionsID
			WHEN MC.PlanID = 77661 THEN 5058
			WHEN MC.PlanID = 77662 THEN 5059
			WHEN MC.PlanID = 77663 THEN 5060
			WHEN MC.PlanID = 77664 THEN 5061
			WHEN MC.PlanID = 77666 THEN 5071
			WHEN MC.PlanID = 77667 THEN 5073
			WHEN MC.PlanID = 77668 THEN 9924
			WHEN MC.PlanID = 77669 THEN 9925
			else 1
			END
		,68                                                               -- EmployersID
		,0                                                                -- eeCoverageLevelsID
		,MC.CoverageBeginDate                                 -- CoverageBeginDate
		,MC.CoverageChangeDate                                -- CoverageChangeDate
		,CASE                                                       -- CoverageEndDate
			WHEN MC.TerminationDate = '12/31/9999' THEN NULL
			ELSE MC.TerminationDate
			END
		,NULL                                                       -- TerminationAssignmentDate
		,NULL                                                       -- ProductStartDate
		,NULL                                                       -- CarrierStartDate
		,NULL                                                       -- CarrierTerminationDate
		,NULL                                                       -- ProdOptCovTerminationDate
		,MC.CoverageCostChangeDate                            -- CoverageCostChangeDate
		,NULL                                                       -- PseudoSSN
		,18                                                               -- eeElectionTypeID
		,CASE                                                       -- eeEventID
			WHEN MC.ElectionTypeCode IS NOT NULL THEN 29
			END
		,MC.CoverageCostChangeDate                            -- EventDate
		,NULL                                                       -- PCPName1
		,NULL                                                       -- PCPName2
		,0                                                                -- EstPCP1Patient
		,0                                                                -- EstPCP2Patient
		,CASE                                                       -- AssignmentDate
			WHEN PC.PersonsID IS NULL THEN GETDATE()
			END
		,0.00                                                       -- PayPeriodCostPre
		,ISNULL(MC.SubscriberCost,0.00)                       -- PayPeriodCostPost
		,0.00                                                       -- GoalAmount
		,0.00                                                       -- MonthlyCostPre
		,ISNULL(MC.SubscriberCost,0.00)                       -- MonthlyCostPost
		,ISNULL(MC.SubscriberCost,0.00)                       -- MonthlyPremium
		,ISNULL(MC.ChoiceAmt1,0.00)                           -- Volume
		,NULL                                                       -- EmployerKey
		,0.00                                                       -- Rate
		,0.00                                                       -- RatePer
		,0                                                                -- TaxFlag
		,NULL                                                       -- BillingCode
		,NULL                                                       -- ReasonID
		,NULL                                                       -- ReasonText
		,NULL                                                       -- PriorCoverageMonth
		,GETDATE()                                                  -- DataChangeDate
		,-99                                                        -- AuditLogonID
		,0.00                                                       -- Credits
		,0.00                                                       -- OriginalVolume
		,0                                                                -- VolumeAge
		,NULL                                                       -- PaidThroughDate
		,NULL                                                       -- ChangeComment
FROM	DataIOMember ME
INNER JOIN DataIOMemberCoverage MC
	ON	ME.mapJobID	= MC.mapJobID
	AND	ME.MemberID	= MC.MemberID
LEFT JOIN PersonsCampus PC
	ON	ME.mapJobID = PC.mapJobsID
	AND	ME.SSN = REPLACE(PC.SSN,'-','')
WHERE	ME.mapJobID		= @intJobID
	AND	ME.mapErrorCode	IS NULL
	AND	MC.mapErrorCode	IS NULL


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET	@varLogMsg	= 'Insert PC - No PendingCoverageFlag'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*
If there is not a yes/no pending coverage flag =2 record but there is a PendingPersCoverage record in Campera, 
reject the PendingPersCoverage record in Campera by updating the eeApprovalFlag = 4; 
insert (if one does not exist)/overwrite AppPersonCoverage record with the pending coverage flag = 1 record
*/

SET	@varLogMsg	= 'Update APC - PendingCoverageFlag: 1'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET	@varLogMsg	= 'Insert APC - PendingCoverageFlag: 1'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*
(ignore pending coverage flag =1); 
write or update pending coverage flag = 2 to pendingpersoncoverage in campera with eeApprovalFlag =3
*/

SET	@varLogMsg	= 'Update PPC - PendingCoverageFlag: 1 & 2, or just 2'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET	@varLogMsg	= 'Insert PPC - PendingCoverageFlag: 1 & 2, or just 2'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*
If both records exist and the Benefit Coverage Record volume/amount is greater than 0; 
use the volume from the Benefit Coverage Record when writing to AppsPersonCoverage.  
If there is not a yes/no pending coverage flag = 2 record but there is a PendingPersCoverage record in Campera, 
reject  the PendingPersCoverage record in Campera by updating the  eeApprovalFlag = 4
*/

SET	@varLogMsg	= 'Update APC - PendingCoverageFlag: 1'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET	@varLogMsg	= 'Insert APC - PendingCoverageFlag: 1'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*
If both records exist and the Benefit Coverage Record volume/amount is = 0; 
use the volume from the Pending Persons Coverage = 1 when writing to AppsPersonCoverage.
If there is not a yes/no pending coverage flag = 2 record but there is a PendingPersCoverage record in Campera, 
reject  the PendingPersCoverage record in Campera by updating the eeApprovalFlag = 4
*/

SET	@varLogMsg	= 'Update APC - PendingCoverageFlag: 1'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


SET	@varLogMsg	= 'Insert APC - PendingCoverageFlag: 1'



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


	


RETURN



ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO