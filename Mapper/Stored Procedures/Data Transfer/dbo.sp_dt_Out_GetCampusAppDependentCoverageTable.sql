SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusAppDependentCoverageTable    Script Date: 4/5/2002 10:25:35 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusAppDependentCoverageTable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusAppDependentCoverageTable]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusAppDependentCoverageTable]
	@mapEmployersId 	int,
	@mapJobsId 		int
			     
/******************************************************************
Purpose :   This will move the Dependent Coverage Information from Campus to this database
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
IF @intNewEmpID = 0 or @intNewEmpID IS Null
	SET @intNewEmpID = @mapEmployersId

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @mapJobsID, DEFAULT ,@varServerName OUTPUT,@varDatabaseName OUTPUT,@intCurrentDatabase OUTPUT, @intServerAddressesID OUTPUT

/*Delete the old records first */
DELETE 
FROM 		AppDependentCoverageCampus
WHERE 	mapEmployersID = @mapEmployersID
OR	 	mapEmployersID = @intNewEmpID
-- AND		mapJobsID = @mapJobsID

/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = 'INSERT INTO dbo.AppDependentCoverageCampus(mapEmployersID,
				mapJobsID,
				AppDepRecordID,
				DependentCoveragesID,
				DependentsID,
				PersonsCoverageID,
				HasCOB,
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
				EmployerKey,
				eeApprovalFlagID,
				ApprovedBy,
				ApprovalDate,
				SynchFlag,
				RejectionReason,
				ProofDocument,
				ProofSubmissionDate,
				updateNum,
				SaveOrder,
				AppPersonRecordID,
				DataChangeDate,
				AuditLogonID)
		Select ' + CONVERT(varchar(5), @mapEmployersID) + ', ' + char(13) +
--			CONVERT(varchar(5), @mapJobsID) + ',' + char(13) +
			'-1, ' + char(13) +
			'DC.AppDepRecordID,
			DC.DependentCoveragesID,
			DC.DependentsID,
			DC.PersonsCoverageID,
			DC.HasCOB,
			DC.CoverageBeginDate,
			DC.CoverageChangeDate,
			DC.CoverageEndDate,
			DC.COBRABegin,
			DC.COBRAEnd,
			DC.COBRAPaidThru,
			DC.eeElectionTypeID,
			DC.eeEventID,
			DC.EventDate,
			DC.PCPName1,
			DC.PCPName2,
			DC.EmployerKey,
			DC.eeApprovalFlagID,
			DC.ApprovedBy,
			DC.ApprovalDate,
			DC.SynchFlag,
			DC.RejectionReason,
			DC.ProofDocument,
			DC.ProofSubmissionDate,
			DC.updateNum,
			DC.SaveOrder,
			DC.AppPersonRecordID,
			DC.DataChangeDate,
			DC.AuditLogonID'

		SELECT @varSql = @varSql + char(13) +
			'FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[AppDependentCoverage] DC' + char(13) +
			char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Dependents] D' + char(13) +
			char(9) + char(9) + 'ON DC.DependentsID = D.DependentsID' + char(13) +
			char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] P' + char(13) +
			char(9) + char(9) + 'ON D.PersonsID = P.PersonsID' + char(13) +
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
		BEGIN
	     		RAISERROR('New records could not be inserted into DependentCoverageCAMPUS table.', 16, 1)
   		END

	RETURN



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

