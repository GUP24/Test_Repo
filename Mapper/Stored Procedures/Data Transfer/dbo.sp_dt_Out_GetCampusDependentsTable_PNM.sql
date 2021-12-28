SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusDependentsTable_PNM    Script Date: 4/5/2002 10:25:36 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusDependentsTable_PNM]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusDependentsTable_PNM]
GO


CREATE procedure [dbo].[sp_dt_Out_GetCampusDependentsTable_PNM]
	@mapEmployersId 	int,
	@mapJobsId 		int
			     
/******************************************************************
Purpose :   This will move the Dependent Information from Campus to this database
		It will
		1.  Deletes the Table that is going to be loaded
		2.  Load the Info from the Campus based on EmployersID

Inputs  :   	EmployersID	@mapEmployersId 
		JobID		@mapJobsId 
		
Returns :   	None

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
*******************************************************************/

AS

set nocount on
SET XACT_ABORT ON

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
DECLARE @intNewEmpID 	int

EXEC sp_get_Migrated_EmployersID @mapEmployersId,  @mapJobsId, @intNewEmpID OUTPUT

-- If that company has not been migrated, use the original employers id
IF @intNewEmpID = 0 OR @intNewEmpID IS NULL
	SET @intNewEmpID = @mapEmployersId

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @mapJobsID, DEFAULT ,@varServerName OUTPUT,@varDatabaseName OUTPUT,@intCurrentDatabase OUTPUT, @intServerAddressesID OUTPUT

/*Delete the old records first */
DELETE 
FROM 		DependentsCampus
WHERE 	mapEmployersID = @mapEmployersId 	
OR		mapEmployersID = @intNewEmpID 	
--AND	mapJobsID = @mapJobsID

/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = 'INSERT INTO dbo.DependentsCampus(mapEmployersID,
					MapJobsID,
					DependentsID,
					PersonsID,
					DependentOrder,
					IsBeneficiary,
					FirstName,
					MiddleName,
					LastName,
					Gender,
					SSN,
					TaxID,
					DateOfBirth,
					eeMaritalStatusID,
					Title,
					Email,
					SameAddressAsPerson,
					Address,
					Address2,
					City,
					State,
					Zip,
					HomePhone,
					WorkPhone,
					eeDependentRelationID,
					eeDependentStatusID,
					PayRollID,
					EmployerKey,
					updateNum,
					COBRAFlag,
					DataChangeDate,
					AuditLogonID)
		Select ' + CONVERT(varchar(5), @mapEmployersID) + ',' + char(13) +
			--CONVERT(varchar(5), @mapJobsID) + ',' + char(13) +
			' -1, ' +
			'D.DependentsID,
			D.PersonsID,
			D.DependentOrder,
			D.IsBeneficiary,
			D.FirstName,
			D.MiddleName,
			D.LastName,
			D.Gender,
			D.SSN,
			D.TaxID,
			D.DateOfBirth,
			D.eeMaritalStatusID,
			D.Title,
			D.Email,
			D.SameAddressAsPerson,
			D.Address,
			D.Address2,
			D.City,
			D.State,
			D.Zip,
			D.HomePhone,
			D.WorkPhone,
			D.eeDependentRelationID,
			D.eeDependentStatusID,
			D.PayRollID,
			D.EmployerKey,
			D.updateNum,
			D.COBRAFlag,
			D.DataChangeDate,
			D.AuditLogonID'

		SELECT @varSql = @varSql + char(13) +
--			'FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Dependents_PNM] D' + char(13) + 
--			char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons_PNM] P' + char(13) +
			'FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Dependents] D' + char(13) + 
			char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] P' + char(13) +
			char(9) + char(9) + 'ON D.PersonsID = P.PersonsID' + char(13) +
			char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] EL' + char(13) +
			char(9) + char(9) + 'ON P.EmployersLocationID = EL.EmployersLocationID' + char(13) +
			'WHERE EL.EmployersID = ' + CAST(@intNewEmpID AS varchar)
			
	--print @varSQL	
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
	     	RAISERROR('New records could not be inserted into DependentsCAMPUS table.', 16, 1)
   	END 

	RETURN

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

