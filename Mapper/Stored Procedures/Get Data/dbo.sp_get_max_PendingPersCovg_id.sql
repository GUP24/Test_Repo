SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_max_PendingPersCovg_id    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_max_PendingPersCovg_id]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_max_PendingPersCovg_id]
GO


CREATE procedure [dbo].[sp_get_max_PendingPersCovg_id]
	@iEmpID 		int,
	@iJobID 		int,
	@iPersonsCoverageID	int
			     
/******************************************************************
Purpose :   This will retrieve 
			1) the Max(PendingPersRecordID) + 1 From PendingPersCoverage
			2) the Max(SaveOrder) + 1 From PendingPersCoverage Where PersonCoverageID = x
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

		-- Get PendingPersRecordID
		-- Max(PendingPersRecordID) + 1 From PendingPersCoverage
		SET @vcSql = 'SELECT ISNULL(MAX(PendingPersRecordID), 0) + 1
				FROM ' + @vcDBInfo + 'PendingPersCoverage' + ']'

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

