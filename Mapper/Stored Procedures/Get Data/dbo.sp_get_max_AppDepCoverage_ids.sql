SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_max_AppDepCoverage_ids    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_max_AppDepCoverage_ids]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_max_AppDepCoverage_ids]
GO

CREATE procedure [dbo].[sp_get_max_AppDepCoverage_ids]
	@iEmpID 		int,
	@iJobID 		int,
	@iPersonsCoverageID	int,
	@iDependentsID	int
			     
/******************************************************************
Purpose :   	This will retrieve the AppDepRecordID, DependentCoverageID, SaveOrder for the
		AppDependentCoverage table to use in Mapper

Inputs  :   	EmployersId	@iEmpID 
		JobID		@iJobID 
		
Returns :   	AppDepRecordID
		DependentCoverageID
		SaveOrder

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

		-- Get AppDepRecordID
		-- Max(AppDepRecordID) +1 From AppDependentCoverage
		SET @vcSql = 	'SELECT MAX(AppDepRecordID) + 1
				FROM ' + @vcDBInfo + 'AppDependentCoverage' + ']'

		-- PRINT @vcSql
		EXEC(@vcSql)

		-- Get DependentCoverageID
		-- Max(DependentCoverageID) +1 From AppDependentCoverage
		SET @vcSql = 	'SELECT MAX(DependentCoveragesID) + 1
				FROM ' + @vcDBInfo + 'AppDependentCoverage' + ']'

		-- PRINT @vcSql
		EXEC(@vcSql)

		-- Max(DependentCoverageID) +1 From DependentCoverage
		SET @vcSql = 	'SELECT MAX(DependentCoveragesID) + 1
				FROM ' + @vcDBInfo + 'DependentCoverage' + ']'

		-- PRINT @vcSql
		EXEC(@vcSql)

		-- Get SaveOrder
		-- Max(SaveOrder) +1 From AppDependentCoverage Where PersonsCoverageID = x and DependentsID = x
		SET @vcSql = 	'SELECT ISNULL(MAX(SaveOrder), 0) + 1
				FROM ' + @vcDBInfo + 'AppDependentCoverage' + ']
				WHERE PersonsCoverageID = ' + CONVERT(varchar(10), @iPersonsCoverageID) + '
				AND DependentsID = ' + CONVERT(varchar(10), @iDependentsID) 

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

