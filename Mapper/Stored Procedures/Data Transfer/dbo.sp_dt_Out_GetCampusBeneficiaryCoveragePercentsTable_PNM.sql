SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTable_PNM    Script Date: 4/5/2002 10:25:35 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTable_PNM]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTable_PNM]
GO


CREATE procedure [dbo].[sp_dt_Out_GetCampusBeneficiaryCoveragePercentsTable_PNM]
	@mapEmployersId int,
	@mapJobsId 		int
			     
/******************************************************************
Purpose :   This will move the BeneficiaryCoveragePercents Information from Campus to this database
			It will
				1.  Deletes the Table that is going to be loaded
				2.  Load the Info from the Campus based on EmployersID

Inputs  :   EmployersID	@mapEmployersId 
			JobID		@mapJobsId 
		
Returns :   None

Authors :	Hung Bui Created	08/31/2001
*******************************************************************/

AS

set nocount on
SET XACT_ABORT ON

DECLARE @intErrNo 		int
DECLARE @varServerName 	varchar(255)
DECLARE @varDatabaseName 	varchar(255)
DECLARE @varUserName 	varchar(255)
DECLARE @varPassword 	varchar(255)
DECLARE @intCurrentDatabase 	int
DECLARE @varSql		varchar(8000)	/* Store SQL string to execute */
DECLARE @varProv		varchar(255)	/* Store LinkedServer Provider Name */
DECLARE @varProvider		varchar(255)	/* Store LinkedServer Provider string */
DECLARE @intSourceServerID	int
DECLARE @intDestServerID	int
DECLARE @intServerID		int
DECLARE @varDirection	varchar(10)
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
FROM 		BeneficiaryCoveragePercentsCampus
WHERE 	mapEmployersID = @mapEmployersID
OR		mapEmployersID = @intNewEmpID
-- AND		mapJobsID = @mapJobsID

/* Insert the Persons Coverage Records from the Campus into the Clone (This Database) */
SELECT @varSql = 'INSERT INTO dbo.BeneficiaryCoveragePercentsCampus(mapEmployersID,
					mapJobsID,
					DependentsID,
					PersonsCoverageID,
					IsPrimary,
					Percentage,
					DataChangeDate,
					AuditLogonID)
		SELECT ' + CONVERT(varchar(5), @mapEmployersID) + ', 
			-1, 
			BCP.DependentsID, 
			BCP.PersonsCoverageID, 
			BCP.IsPrimary, 
			BCP.Percentage,
			BCP.DataChangeDate, 
			BCP.AuditLogonID'

		SELECT @varSql = @varSql + char(13) +
			'FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Dependents_PNM] D' + char(13) + 
			char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[BeneficiaryCoveragePercents_PNM] BCP' + char(13) +
			char(9) + char(9) + 'ON D.DependentsID = BCP.DependentsID' + char(13) +
			char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons_PNM] P' + char(13) +
			char(9) + char(9) + 'ON D.PersonsID = P.PersonsID' + char(13) +
			char(9) + 'INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] EL' + char(13) +
			char(9) + char(9) + 'ON P.EmployersLocationID = EL.EmployersLocationID' + char(13) +
			'WHERE EL.EmployersID = ' + CONVERT(varchar(5), @intNewEmpID)
			
	-- PRINT @varSQL	
	EXEC(@varSql)

    	IF @@ERROR <> 0 
      		BEGIN
	         		SELECT @intErrNo  = 1

         			GOTO ERRHANDLER
      		END

RETURN

ERRHANDLER:
	IF @intErrNo = 1
		BEGIN
		     RAISERROR('New records could not be inserted into DependentsCAMPUS table.', 16, 1)
   		END

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

