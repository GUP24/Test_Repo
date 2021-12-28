SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusPendingPerCovTableEmployerKey_Truncate    Script Date: 4/5/2002 10:25:37 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusPendingPerCovTableEmployerKey_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusPendingPerCovTableEmployerKey_Truncate]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusPendingPerCovTableEmployerKey_Truncate] (
										@intEmployersId int,
										@intJobsID int,
										@intFileLoadLogID int,
										@intNextYearMode int,
										@intPrintSQLOnly int = 0)

			     
/******************************************************************
Purpose :   This will move the Person Pending Coverage Information from Campus to this database
			It will
			1.  Deletes the Table that is going to be loaded
			2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Christopher Richards	Created		3/5/2002

			Hung Bui				Created		03/12/2003
			
			Richard W Collins		Modified	08/23/2005
			Replaced TRUNC. with DELETE FROM and added Debug Print Parameter
*******************************************************************/

AS

set nocount on

DECLARE @intErrNo 		int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE	@varPendingTableName	varchar(255)
DECLARE @varPendingPersCovField	varchar(100)
DECLARE	@varAppPersonRecordID	varchar(100)
DECLARE @varProcessFlag			varchar(100)
DECLARE	@varLSPrefix	varchar(255)
DECLARE @varConFlag				varchar(100)
DECLARE @varConDate				varchar(100)
/*
	DECLARE @mapEmployersId int
	DECLARE @mapJobsID int
	DECLARE @mapFileLoadLogID int
	DECLARE	@intNextYearMode int

	SET 	@mapjobsid=209
	SET 	@mapEmployersId=54
	SET	@mapFileLoadLogID = -1
	SET	@intNextYearMode = 0
*/

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

/*Delete the old records first */
DELETE FROM PendingPersCoverageCampus


--Get the Pending Coverage Table (Depending On Next Year Flag)
IF	@intNextYearMode = 0
	BEGIN
		SET	@varPendingTableName 	= 'PendingPersCoverage'
		SET	@varPendingPersCovField	= 'PendingPersRecordID'
		SET	@varAppPersonRecordID	= 'AppPersonRecordID'
		SET	@varProcessFlag			= 'ProcessFlag'
		SET	@varConFlag 			= '0'
		SET	@varConDate				= 'NULL'
	END
ELSE
	BEGIN
		SET	@varPendingTableName 	= 'NextYearPendingPersCoverage'
		SET	@varPendingPersCovField	= ''''''
		SET	@varAppPersonRecordID 	= ''''''
		SET	@varProcessFlag			= ''''''
		SET	@varConFlag 			= 'ConfirmationFlag'
		SET	@varConDate				= 'ConfirmationDateTime'
	END
	
/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = 'INSERT INTO dbo.PendingPersCoverageCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PendingPersRecordID],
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
				[ProcessFlag],
				[TaxFlag],
				[BillingCode],
				[ReasonID],
				[ReasonText],
				[AppPersonRecordID],
				[PriorCoverageMonth],
				[ConfirmationFlag],
				[ConfirmationDateTime],
				[DataChangeDate],
				[AuditLogonID],
				[ChangeFlag]
				)
		SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ', ' + 
				@varPendingPersCovField + ',
				PPC.[PersonsCoverageID],
				Null,
				PPC.[PersonsID],
				Null,
				PPC.[ProductsID],
				PPC.[OptionsID],
				PPC.[EmployersID],
				PPC.[eeCoverageLevelsID],
				PPC.[CoverageBeginDate],
				PPC.[CoverageChangeDate],
				PPC.[CoverageEndDate],
				PPC.[TerminationAssignmentDate],
				PPC.[ProductStartDate],
				PPC.[CarrierStartDate],
				PPC.[CarrierTerminationDate],
				PPC.[ProdOptCovTerminationDate],
				PPC.[CoverageCostChangeDate],
				PPC.[PseudoSSN],
				PPC.[eeElectionTypeID],
				PPC.[eeEventID],
				PPC.[EventDate],
				PPC.[PCPName1],
				PPC.[PCPName2],
				PPC.[EstPCP1Patient],
				PPC.[EstPCP2Patient],
				PPC.[AssignmentDate],
				PPC.[PayPeriodCostPre],
				PPC.[PayPeriodCostPost],
				PPC.[GoalAmount],
				PPC.[MonthlyCostPre],
				PPC.[MonthlyCostPost],
				PPC.[MonthlyPremium],
				PPC.[Volume],
				PPC.[EmployerKey],
				PPC.[eeApprovalFlagID],
				PPC.[ApprovedBy],
				PPC.[ApprovalDate],
				PPC.[RejectionReason],
				PPC.[ProofDocument],
				PPC.[ProofSubmissionDate],
				PPC.[ProofRequiredDate],
				PPC.[Rate],
				PPC.[RatePer], ' + 
				@varProcessFlag + ', 
				PPC.[TaxFlag],
				PPC.[BillingCode],
				PPC.[ReasonID],
				PPC.[ReasonText], ' + 
				@varAppPersonRecordID + ', 
				PPC.[PriorCoverageMonth], ' +
				@varConFlag + ', ' + 
				@varConDate + ',
				PPC.[DataChangeDate],
				PPC.[AuditLogonID],
				Null
				'
		SELECT @varSql = @varSql + ' 
			FROM 	' + @varLSPrefix + '[' + @varPendingTableName + '] AS PPC
					INNER JOIN ' + @varLSPrefix + '[Persons] AS P ON PPC.PersonsID = P.PersonsID
					INNER JOIN ' + @varLSPrefix + '[EmployersLocation] EL ON P.EmployersLocationID = EL.EmployersLocationID
					INNER JOIN ' + @varLSPrefix + '[Employers] E ON EL.EmployersID = E.EmployersID
			WHERE 	E.EmployerKey = ''' + CONVERT(varchar, @intEmployersID) + '''
			AND		EL.LocationFlag = 0'
			
			
	If (@intPrintSQLOnly = 1)
		PRINT (@varSql)
	ELSE
		EXEC (@varSql)



	IF @@ERROR <> 0 
      		BEGIN
         		SELECT @intErrNo  = 0
         		GOTO ERRHANDLER
      		END


ERRHANDLER:

   IF @intErrNo = 0
		begin		
	     	RAISERROR('New records could not be inserted into PendingPersCoverageCampus table.', 16, 1)
   		end 


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

