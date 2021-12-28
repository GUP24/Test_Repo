SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_max_AppPersonCovg_ids    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_max_AppPersonCovg_ids]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_max_AppPersonCovg_ids]
GO

CREATE procedure [dbo].[sp_get_max_AppPersonCovg_ids]
	@iEmpID 		int,
	@iJobID 		int,
	@iPersonsCoverageID	int
			     
/******************************************************************
Purpose :   	This will retrieve 
		1) the Max(AppPersonRecordID) + 1 From AppPersonCoverage
		2) the Max(PersonCoverageID) + 1 From AppPersonCoverage
		3) the Max(PersonCoverageID) + 1 From PersonCoverage
		4) the Max(PersonCoverageID) + 1 From PendingPersonCoverage
		5) the Max(SaveOrder) + 1 From AppPersonCoverage Where PersonCoverageID = x
		for the AppPersonCoverage table to use in Mapper

Inputs  :   	EmployersId	@iEmpID 
		JobID		@iJobID 
		
Returns :   	SaveOrder

Authors :	Hung Bui		Created		09/21/2001
*******************************************************************/

AS

set nocount on
SET XACT_ABORT ON

DECLARE @iErrNo 		int
DECLARE @iCurrentDatabase 	int
DECLARE @iServerAddressesID	int

DECLARE @vcServerName 	varchar(255)
DECLARE @vcDatabaseName 	varchar(255)
DECLARE @vcSql		varchar(8000)	/* Store SQL string to execute */
DECLARE @vcMsg		varchar(255)
DECLARE @vcDBInfo		varchar(255)

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @iJobID, DEFAULT, @vcServerName OUTPUT, @vcDatabaseName OUTPUT, @iCurrentDatabase OUTPUT, @iServerAddressesID OUTPUT

IF  @iCurrentDatabase != 0
	PRINT ''
ELSE
	BEGIN
		SET @vcDBInfo = '[' + @vcServerName + '].[' +@vcDatabaseName + '].[dbo].[' 

		-- Get AppPersonRecordID
		-- Max(AppPersonRecordID) + 1 From AppPersonCoverage
		SET @vcSql = 'SELECT MAX(AppPersonRecordID) + 1
				FROM ' + @vcDBInfo + 'AppPersonCoverage' + ']'

		-- PRINT @vcSql
		EXEC(@vcSql)
		
		-- Max(PersonCoverageID) + 1 From AppPersonCoverage
		SET @vcSql = 'SELECT Max(PersonsCoverageID) + 1
				FROM ' + @vcDBInfo + 'AppPersonCoverage' + ']'

		-- PRINT @vcSql
		EXEC(@vcSql)
		
		-- Max(PersonCoverageID) + 1 From PersonCoverage
		SET @vcSql = 'SELECT Max(PersonsCoverageID) + 1
				FROM ' + @vcDBInfo + 'PersonCoverage' + ']'

		-- PRINT @vcSql
		EXEC(@vcSql)
		
		-- Max(PersonCoverageID) + 1 From PendingPersonCoverage
		SET @vcSql = 'SELECT Max(PersonsCoverageID) + 1
				FROM ' + @vcDBInfo + 'PendingPersCoverage' + ']'

		-- PRINT @vcSql
		EXEC(@vcSql)
		
		-- Max(SaveOrder) + 1 From AppPersonCoverage Where PersonCoverageID = x
		SET @vcSql = 'SELECT  ISNULL(Max(SaveOrder), 0) + 1
				FROM ' + @vcDBInfo + 'AppPersonCoverage' + ']
				WHERE PersonsCoverageID = ' + CONVERT(varchar(10), @iPersonsCoverageID)

		-- PRINT @vcSql
		EXEC(@vcSql)
	END

RETURN

ERRHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN ''
			
			ELSE 'Unknown error occured.'
		END
		
	RAISERROR(@vcMsg, 16, 1)
	
	RETURN
	






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

