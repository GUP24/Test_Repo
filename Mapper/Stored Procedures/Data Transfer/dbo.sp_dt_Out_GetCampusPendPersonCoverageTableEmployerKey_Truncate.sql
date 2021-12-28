SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusPendPersonCoverageTableEmployerKey_Truncate    Script Date: 4/5/2002 10:25:37 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusPendPersonCoverageTableEmployerKey_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusPendPersonCoverageTableEmployerKey_Truncate]
GO



CREATE procedure [dbo].[sp_dt_Out_GetCampusPendPersonCoverageTableEmployerKey_Truncate] (
											@intEmployersId int,
			     							@intJobsId int,
			     							@intFileLoadLogID int,
											@intPrintSQLOnly int = 0)
			     
/******************************************************************
Purpose :   This will move the Person Coverage Information from Campus to this database
			It will
			1.  Deletes the Table that is going to be loaded
			2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Christopher Richards	Created
			Hung Bui		Modified	07/17/2001
						1) Dropped LinkedServer
						2) Add LinkedServer
						3) Using variable names for ServerName, DatabaseName, UserName,
							and Password
			Christopher Richards	Modified	07/26/2001
						--Reads the Direction of the Load
						to grab the Source or Dest Server
						--Changed the Delete statement of the
						mapperCampus Tables so that just
						the records for the mapEmployersID 
						and mapJobs ID are Deleted

			Christopher Richards 	4.5 Compatible 		7/18/2002
			
			Richard W Collins		Modified			08/23/2005
			Replaced TRUNC. with DELETE FROM and added Debug Print Parameter
*******************************************************************/

AS

set nocount on

DECLARE @intErrNo 		int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE	@varLSPrefix	varchar(255)

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT

/*Delete the old records first */
DELETE FROM PendingPersCoverageCampus


/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = 'INSERT INTO dbo.PendingPersCoverageCampus
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[PendingPersRecordID],
				[PersonsCoverageID],
				[PersonsID],
				[ProductsID],
				[OptionsID],
				[EmployersID],
				[eeCoverageLevelsID],
				[CoverageBeginDate],
				[CoverageChangeDate],
				[CoverageEndDate],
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
				[ProcessFlag],
				[TaxFlag],
				[AppPersonRecordID],
				[ConfirmationFlag],
				[ConfirmationDateTime],
				[DataChangeDate],
				[AuditLogonID] 
				)
		SELECT ' + 
				CONVERT(varchar, @intEmployersID) + ',' + 
				CONVERT(varchar, @intJobsID) + ',' + 
				CONVERT(varchar, @intFileLoadLogID) + ', 
				PPC.[PendingPersRecordID],
				PPC.[PersonsCoverageID],
				PPC.[PersonsID],
				PPC.[ProductsID],
				PPC.[OptionsID],
				PPC.[EmployersID],
				PPC.[eeCoverageLevelsID],
				PPC.[CoverageBeginDate],
				PPC.[CoverageChangeDate],
				PPC.[CoverageEndDate],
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
				PPC.[ProcessFlag],
				PPC.[TaxFlag],
				PPC.[AppPersonRecordID],
				PPC.[ConfirmationFlag],
				PPC.[ConfirmationDateTime],
				PPC.[DataChangeDate],
				PPC.[AuditLogonID] 
				'
		SELECT @varSql = @varSql + ' 
			FROM ' + @varLSPrefix + '[PendingPersCoverage] AS PPC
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
	     RAISERROR('New records could not be inserted into PendingPersCoverageCAMPUS table.', 16, 1)
   end 





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

