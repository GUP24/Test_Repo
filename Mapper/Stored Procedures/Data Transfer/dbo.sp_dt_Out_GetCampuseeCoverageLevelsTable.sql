SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_GetCampuseeCoverageLevelsTable    Script Date: 4/5/2002 10:25:36 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_GetCampuseeCoverageLevelsTable]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_GetCampuseeCoverageLevelsTable]
GO

CREATE procedure [dbo].[sp_dt_Out_GetCampuseeCoverageLevelsTable]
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

Authors :	Hung Bui		Created		10/10/2001
*******************************************************************/

AS

set nocount on
SET XACT_ABORT ON

DECLARE @intErrNo 		int
DECLARE @varServerName 	varchar(255)
DECLARE @varDatabaseName 	varchar(255)
DECLARE @intCurrentDatabase 	int
DECLARE @varSql		varchar(8000)	/* Store SQL string to execute */
DECLARE @intServerAddressesID	int

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @mapJobsID, DEFAULT ,@varServerName OUTPUT,@varDatabaseName OUTPUT,@intCurrentDatabase OUTPUT, @intServerAddressesID OUTPUT

/*Delete the old records first */
DELETE 
FROM 		cameeCoverageLevels

/* Insert the Persons Records from the Campus into the Clone (This Database) */
SET @varSql = 'INSERT INTO dbo.cameeCoverageLevels
		SELECT [eeCoverageLevelsID],
		[CoverageLevelDescription],
		[eeCoverageLevelOrder],
		[IncludeSpouse],
		[IncludeChild],
		[TotalDependents],
		[DataChangeDate],
		[AuditLogonID]

		FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[eeCoverageLevels] AS e' + char(13)

	-- PRINT @varSql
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
		     	RAISERROR('New records could not be inserted into cameeCoverageLevels table.', 16, 1)
   		END

	RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

