SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampusNextYearOptionsTable    Script Date: 4/5/2002 10:25:36 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampusNextYearOptionsTable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampusNextYearOptionsTable]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampusNextYearOptionsTable]
	@mapEmployersId 	int,
	@mapJobsId 		int
			     
/******************************************************************
Purpose :   This will move the information from Campus to this database
		It will
		1.  Deletes the Table that is going to be loaded
		2.  Load the Info from the Campus based on EmployersID

Inputs  :   	EmployersId		@mapEmployersId 
		JobID			@mapJobsId 
		
Returns :   	None

Authors :	Hung Bui		Created		09/18/2001
					1) Dropped LinkedServer
					2) Add LinkedServer
					3) Using variable names for ServerName, DatabaseName, UserName,
						and Password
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

EXEC sp_get_Migrated_EmployersID @mapEmployersID,  @mapJobsId, @intNewEmpID OUTPUT

-- If that company has not been migrated, use the original employers id
IF @intNewEmpID = 0 OR @intNewEmpID IS NULL
	SET @intNewEmpID = @mapEmployersID

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @mapJobsID, DEFAULT ,@varServerName OUTPUT,@varDatabaseName OUTPUT,@intCurrentDatabase OUTPUT, @intServerAddressesID OUTPUT

/*Delete the old records first */
DELETE 
FROM 		camOptions
WHERE 	EmployersID = @mapEmployersID
OR		EmployersID = @intNewEmpID

/* Insert the Persons Records from the Campus into the Clone (This Database) */
SET @varSql = 'INSERT INTO dbo.camOptions
		SELECT [OptionsID],
		[ProductsID],
		[EmployersID],
		[OptionName],
		[OptionOrder],
		[eeProductsID],
		[eeOptionsID],
		[eeCarriersID],
		[HomeZipEligibiltyType],
		[WorkZipEligibilityType],
		[LocationZipEligibilityType],
		[DependencyProductFlag],
		[LockInMonths],
		[LockOutMonths],
		[SalaryMultiple],
		[FlatAmount],
		[EOI_Step_Limit],
		[MaximumStep],
		[OptOutFlag],
		[PCP1Flag],
		[PCP2Flag],
		[DeductionCode],
		[CarrierLink],
		[CarrierLinkDescription],
		[PhysicianFindLink],
		[EmployerKey],
		[SalaryFreezeFlag],
		[DataChangeDate],
		[AuditLogonID]
		FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[NextYearOptions] o' + char(13) + '
		WHERE o.EmployersID = ' + CAST(@intNewEmpID AS varchar)

-- PRINT @varSql
EXEC(@varSql)

IF @@ERROR <> 0 
	BEGIN
         		SELECT @intErrNo  = 0
		         	
		GOTO ERRHANDLER
      	END

-- Use mapper EmployersID value
UPDATE	camOptions
SET		EmployersID = @mapEmployersID
WHERE	EmployersID = @intNewEmpID

RETURN

ERRHANDLER:
   	IF @intErrNo = 0
		BEGIN
		     	RAISERROR('New records could not be inserted into camOptions table.', 16, 1)
   		END

	RETURN
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

