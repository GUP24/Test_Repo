SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusConsolidatedPendingPerCovTableEmployerKey_Truncate    Script Date: 4/5/2002 10:25:35 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusConsolidatedPendingPerCovTableEmployerKey_Truncate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusConsolidatedPendingPerCovTableEmployerKey_Truncate]
GO


CREATE procedure [dbo].[sp_dt_Out_GetCampusConsolidatedPendingPerCovTableEmployerKey_Truncate] (@mapEmployersId int,@mapJobsID int,
			@intPrintSQLOnly int = 0)

			     
/******************************************************************
Purpose :   This will move the Person Pending Coverage Information from Campus to this database
		It will
		1.  Deletes the Table that is going to be loaded
		2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :  	None

Authors :	Ron Samardar			Created

			Richard W Collins		Modified		08/23/2005
			Removed TRUNC. and replaced with DELETE FROM
			Added Debug Print Parameter
*******************************************************************/

AS

set nocount on

DECLARE @intErrNo 		int
DECLARE @varServerName 		varchar(255)
DECLARE @varDatabaseName 	varchar(255)
DECLARE @varUserName 		varchar(255)
DECLARE @varPassword 		varchar(255)
DECLARE @intCurrentDatabase 	int
DECLARE @varSql		 	varchar(8000)	/* Store SQL string to execute */
DECLARE @varProv		varchar(255)	/* Store LinkedServer Provider Name */
DECLARE @varProvider		varchar(255)	/* Store LinkedServer Provider string */
DECLARE @intSourceServerID	int
DECLARE @intDestServerID	int
DECLARE @intServerID		int
DECLARE @varDirection		varchar(10)
DECLARE @intServerAddressesID	int

/*
DECLARE @mapEmployersId int
DECLARE @mapJobsID int

SET @mapEmployersId=208
SET @mapEmployersId=53
*/

--set @varServerName='10.25.128.20'
--set @varDatabaseName='v31_Campus'
/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @mapJobsID, DEFAULT ,@varServerName OUTPUT,@varDatabaseName OUTPUT,
@intCurrentDatabase OUTPUT, @intServerAddressesID OUTPUT

/*Delete the old records first */
DELETE FROM CamPendingPersCoverage


/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = 'INSERT INTO dbo.CamPendingPersCoverage(
	[PendingPersRecordID],
	[PersonsCoverageID],
	[PersonsID],
	[ProductsID],
	[OptionsID],
	[EmployersID],
	[HasCOB],
	[eeCoverageLevelsID],
	[CoverageBeginDate],
	[CoverageChangeDate],
	[CoverageEndDate],
	[COBRABegin],
	[COBRAEnd],
	[COBRAPaidThru],
	[eeElectionTypeID],
	[eeEventID],
	[EventDate],
	[PCPName1],
	[PCPName2],
	[PayPeriodCost],
	[GoalAmount],
	[MonthlyCost],
	[MonthlyPremuim],
	[Volume],
	[EmployerKey],
	[updateNum],
	[Rate],
	[DataChangeDate],
	[AuditLogonID])
		SELECT  
			PC.[PendingPersRecordID],
			PC.[PersonsCoverageID],
			PC.[PersonsID],
			PC.[ProductsID],
			PC.[OptionsID],
			PC.[EmployersID],
			PC.[HasCOB],
			PC.[eeCoverageLevelsID],
			PC.[CoverageBeginDate],
			PC.[CoverageChangeDate],
			PC.[CoverageEndDate],
			PC.[COBRABegin],
			PC.[COBRAEnd],
			PC.[COBRAPaidThru],
			PC.[eeElectionTypeID],
			PC.[eeEventID],
			PC.[EventDate],
			PC.[PCPName1],
			PC.[PCPName2],
			PC.[PayPeriodCost],
			PC.[GoalAmount],
			PC.[MonthlyCost],
			PC.[MonthlyPremuim],
			PC.[Volume],
			PC.[EmployerKey],
			PC.[updateNum],
			PC.[Rate],
			PC.[DataChangeDate],
			PC.[AuditLogonID]'

		SELECT @varSql = @varSql + 
			' FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[PendingPersCoverage] PC' + 
				' INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] P' + 
					' ON PC.PersonsID = P.PersonsID' + 
				' INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] EL' + 
					' ON P.EmployersLocationID = EL.EmployersLocationID' + 
				' INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Employers] E' + 
					' ON EL.EmployersID = E.EmployersID' + 
			' WHERE E.EmployerKey = ' + CONVERT(varchar, @mapEmployersID) +
			' and PC.eeApprovalFlagID=2'
			
			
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
	begin		
	     RAISERROR('New records could not be inserted into PersonCoverageCAMPUS table.', 16, 1)
   end 

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

