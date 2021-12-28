SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusAppPersonCoverageTable    Script Date: 4/5/2002 10:25:35 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusAppPersonCoverageTable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusAppPersonCoverageTable]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusAppPersonCoverageTable]
	@mapEmployersId 	int,
	@mapJobsId 		int
			     
/******************************************************************
Purpose :   This will move the Person Coverage Information from Campus to this database
		It will
		1.  Deletes the Table that is going to be loaded
		2.  Load the Info from the Campus based on EmployersID

Inputs  :   	EmployersID	@mapEmployersId 
		JobID		@mapJobsId 
		
Returns :   	None

Authors :	Hung Bui	Created		10/01/2001
*******************************************************************/

AS

set nocount on
SET XACT_ABORT ON

DECLARE @intErrNo 		int
DECLARE @varServerName 		varchar(255)
DECLARE @varDatabaseName 	varchar(255)
DECLARE @intCurrentDatabase 	int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE @intServerAddressesID	int

DECLARE @intNewEmpID 	int

EXEC sp_get_Migrated_EmployersID @mapEmployersId,  @mapJobsId, @intNewEmpID OUTPUT

-- If that company has not been migrated, use the original employers id
IF @intNewEmpID = 0 OR @intNewEmpID IS Null
	SET @intNewEmpID = @mapEmployersId

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @mapJobsID, DEFAULT ,@varServerName OUTPUT,@varDatabaseName OUTPUT,@intCurrentDatabase OUTPUT, @intServerAddressesID OUTPUT

/*Delete the old records first */
DELETE 
FROM 		AppPersonCoverageCampus
WHERE 	mapEmployersID = @mapEmployersID
OR		mapEmployersID = @intNewEmpID
-- AND		mapJobsID = @mapJobsID

/* Insert the AppPersons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = 'INSERT INTO dbo.AppPersonCoverageCampus(mapEmployersID,
					mapJobsID,
					AppPersonRecordID,
					PersonsCoverageID,
					PersonsID,
					ProductsID,
					OptionsID,
					EmployersID,
					HasCOB,
					eeCoverageLevelsID,
					CoverageBeginDate,
					CoverageChangeDate,
					CoverageEndDate,
					COBRABegin,
					COBRAEnd,
					COBRAPaidThru,
					eeElectionTypeID,
					eeEventID,
					EventDate,
					PCPName1,
					PCPName2,
					PayPeriodCost,
					MonthlyCost,
					MonthlyPremuim,
					Volume,
					EmployerKey,
					eeApprovalFlagID,
					ApprovedBy,
					ApprovalDate,
					SynchFlag,
					RejectionReason,
					ProofDocument,
					ProofSubmissionDate,
					ProofRequiredDate,
					updateNum,
					Rate,
					PendingFlag,
					SaveOrder,
					DataChangeDate,
					AuditLogonID)
		SELECT ' + CONVERT(varchar(5), @mapEmployersID) + ', ' + char(13) +
--			CONVERT(varchar(5), @MapJobsID) + ',' + char(13) +
			'-1, ' + char(13) +
			'PC.AppPersonRecordID,
			PC.PersonsCoverageID,
			PC.PersonsID,
			PC.ProductsID,
			PC.OptionsID,
			PC.EmployersID,
			PC.HasCOB,
			PC.eeCoverageLevelsID,
			PC.CoverageBeginDate,
			PC.CoverageChangeDate,
			PC.CoverageEndDate,
			PC.COBRABegin,
			PC.COBRAEnd,
			PC.COBRAPaidThru,
			PC.eeElectionTypeID,
			PC.eeEventID,
			PC.EventDate,
			PC.PCPName1,
			PC.PCPName2,
			PC.PayPeriodCost,
			PC.MonthlyCost,
			PC.MonthlyPremuim,
			PC.Volume,
			PC.EmployerKey,
			PC.eeApprovalFlagID,
			PC.ApprovedBy,
			PC.ApprovalDate,
			PC.SynchFlag,
			PC.RejectionReason,
			PC.ProofDocument,
			PC.ProofSubmissionDate,
			PC.ProofRequiredDate,
			PC.updateNum,
			PC.Rate,
			PC.PendingFlag,
			PC.SaveOrder,
			PC.DataChangeDate,
			PC.AuditLogonID'

		SELECT @varSql = @varSql + char(13) +
			'FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[AppPersonCoverage] PC' + char(13) +
			char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] P' + char(13) +
			char(9) + char(9) + 'ON PC.PersonsID = P.PersonsID' + char(13) +
			char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] EL' + char(13) +
			char(9) + char(9) + 'ON P.EmployersLocationID = EL.EmployersLocationID' + char(13) +
			'WHERE EL.EmployersID = ' + CONVERT(varchar(5), @intNewEmpID)
			
			
	EXEC(@varSql)

	IF @@ERROR <> 0 
      		BEGIN
	         		SELECT @intErrNo  = 0
         			GOTO ERRHANDLER
      		END

RETURN

ERRHANDLER:
	IF @intErrNo = 0
		begin		
			RAISERROR('New records could not be inserted into PersonCoverageCAMPUS table.', 16, 1)
		 end

	RETURN






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

