SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusPendingPerCovTableEmployerKey_Truncate    Script Date: 4/5/2002 10:25:37 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusAppPersonCoverageTableEmployerKey_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusAppPersonCoverageTableEmployerKey_Truncate]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusAppPersonCoverageTableEmployerKey_Truncate] 
		(
			@intEmployersId 	int,
			@intJobsID 			int,
			@intFileLoadLogID 	int,
			@intPrintSQLOnly int = 0
		)

			     
/******************************************************************
Purpose :   This will move the AppPersonCoverage Information from Campus to this database
			It will
			1.  Delete the Table that is going to be loaded
			2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersID	@intEmployersId 
			JobID		@intJobsID 
		
Returns :   None

Authors :	Richard W. Collins 		TD #1102 (BAEDI)
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @intErrNo 				int
DECLARE @varSql		 			varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix			varchar(255)

/*
	DECLARE @mapEmployersId 	int
	DECLARE @mapJobsID 			int
	DECLARE @mapFileLoadLogID 	int
	DECLARE	@intNextYearMode 	int

	SET 	@mapjobsid			= xxx
	SET 	@mapEmployersId		= xxx
	SET		@mapFileLoadLogID 	= -1
	SET		@intNextYearMode 	= 0
*/

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

/*Delete the old records first */
DELETE FROM AppPersonCoverageCampus

	
/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = '
	INSERT 	INTO [AppPersonCoverageCampus]
			(
			[mapEmployersID],
			[mapJobsID],
			[mapFileLoadLogID],
			[AppPersonRecordID],
			[PersonsCoverageID],
			[CampusPersonsCoverageID],
			[PersonsID],
			[CampusPersonsID],
			[ProductsID],
			[OptionsID],
			[EmployersID],
			[eeCoverageLevelsID],
			[CoverageBeginDate],
			[CoverageChangeDate],
			[CoverageEndDate],
			[TerminationAssignmentDate],
			[ProductStartDate],
			[CarrierStartDate],
			[CarrierTerminationDate],
			[ProdOptCovTerminationDate],
			[CoverageCostChangeDate],
			[PseudoSSN],
			[eeElectionTypeID],
			[eeEventID],
			[EventDate],
			[PCPName1],
			[PCPName2],
			[EstPCP1Patient],
			[EstPCP2Patient],
			[AssignmentDate],
			[PayPeriodCostPre],
			[PayPeriodCostPost],
			[GoalAmount],
			[MonthlyCostPre],
			[MonthlyCostPost],
			[MonthlyPremium],
			[Volume],
			[EmployerKey],
			[eeApprovalFlagID],
			[ApprovedBy],
			[ApprovalDate],
			[RejectionReason],
			[ProofDocument],
			[ProofSubmissionDate],
			[ProofRequiredDate],
			[Rate],
			[RatePer],
			[PendingFlag],
			[SaveOrder], 
			[TaxFlag],
			[BillingCode],
			[ReasonID],
			[ReasonText],
			[PriorCoverageMonth],
			[DataChangeDate],
			[AuditLogonID],
			[FlexCreditRecordID], 
			[ExcessCreditRecordID],
			[Credits],
			[OriginalVolume],
			[VolumeAge],
			[PaidThroughDate],
			[ChangeComment],
			[ChangeFlag]
			)
	SELECT ' + 
			CONVERT(varchar, @intEmployersID) + ',' + 
			CONVERT(varchar, @intJobsID) + ',' + 
			CONVERT(varchar, @intFileLoadLogID) + ',
			APC.[AppPersonRecordID],
			APC.[PersonsCoverageID],
			Null,
			APC.[PersonsID],
			Null,
			APC.[ProductsID],
			APC.[OptionsID],
			APC.[EmployersID],
			APC.[eeCoverageLevelsID],
			APC.[CoverageBeginDate],
			APC.[CoverageChangeDate],
			APC.[CoverageEndDate],
			APC.[TerminationAssignmentDate],
			APC.[ProductStartDate],
			APC.[CarrierStartDate],
			APC.[CarrierTerminationDate],
			APC.[ProdOptCovTerminationDate],
			APC.[CoverageCostChangeDate],
			APC.[PseudoSSN],
			APC.[eeElectionTypeID],
			APC.[eeEventID],
			APC.[EventDate],
			APC.[PCPName1],
			APC.[PCPName2],
			APC.[EstPCP1Patient],
			APC.[EstPCP2Patient],
			APC.[AssignmentDate],
			APC.[PayPeriodCostPre],
			APC.[PayPeriodCostPost],
			APC.[GoalAmount],
			APC.[MonthlyCostPre],
			APC.[MonthlyCostPost],
			APC.[MonthlyPremium],
			APC.[Volume],
			APC.[EmployerKey],
			APC.[eeApprovalFlagID],
			APC.[ApprovedBy],
			APC.[ApprovalDate],
			APC.[RejectionReason],
			APC.[ProofDocument],
			APC.[ProofSubmissionDate],
			APC.[ProofRequiredDate],
			APC.[Rate],
			APC.[RatePer], 
			APC.[PendingFlag],
			APC.[SaveOrder],
			APC.[TaxFlag],
			APC.[BillingCode],
			APC.[ReasonID],
			APC.[ReasonText], 
			APC.[PriorCoverageMonth], 
			APC.[DataChangeDate],
			APC.[AuditLogonID],
			APC.[FlexCreditRecordID],
			APC.[ExcessCreditRecordID],
			APC.[Credits],
			APC.[OriginalVolume],
			APC.[VolumeAge],
			APC.[PaidThroughDate],
			APC.[ChangeComment],
			Null
			'

SELECT @varSql = @varSql + ' 
	FROM 	' + @varLSPrefix + '[AppPersonCoverage] AS APC
			INNER JOIN ' + @varLSPrefix + '[Persons] AS P 			ON 	APC.EmployersID 		= 	P.EmployersID
																	AND	APC.PersonsID 			= 	P.PersonsID
			INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL 	ON 	P.EmployersID 			= 	EL.EmployersID
																	AND	P.EmployersLocationID 	= 	EL.EmployersLocationID
			INNER JOIN ' + @varLSPrefix + '[Employers] E 			ON 	EL.EmployersID 			= 	E.EmployersID
	WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
	AND		EL.LocationFlag = 0
	'
			
			
	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)


IF @@ERROR <> 0 
		BEGIN
			SELECT @intErrNo  = 0
			GOTO ERRHANDLER
		END


RETURN


ERRHANDLER:
   IF @intErrNo = 0
		BEGIN		
	     	RAISERROR('New records could not be inserted into PendingPersCoverageCampus table.', 16, 1)
   		END 

	RETURN
	
	
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

