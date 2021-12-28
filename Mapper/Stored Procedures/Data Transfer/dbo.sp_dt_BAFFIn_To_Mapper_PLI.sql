SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_BAFFIn_To_Mapper_PLI    Script Date: 4/5/2002 10:25:34 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_BAFFIn_To_Mapper_PLI]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_BAFFIn_To_Mapper_PLI]
GO

CREATE PROCEDURE [dbo].[sp_dt_BAFFIn_To_Mapper_PLI]
	@iEmpID 		int,
	@iJobID 		int

/******************************************************************
Purpose :   	This stored procedure will execute all the stored procedures
		that will:
		1) perform all edit checks and business rules against the data
		2) move data from the BAFF input tables to the corresponding Mapper tables

Inputs  :		@iEmpID	Employers ID
		@iJobID	Job ID   

Returns :   	None

Authors :	Hung Bui		Created		08/28/2001
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)

/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  @iJobID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT
IF @intLSCurrentDatabase = 1
	SET @varLSPrefix = ''
ELSE	
	SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'

-- EXEC sp_dt_Out_GetCampusTables @iEmpID, @iJobID
exec sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@iEmpID, @iJobID, @varLSPrefix, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
-- PRINT 'Done getting campus tables.'

EXEC sp_ec_client_PLIC @iEmpID, @iJobID
-- PRINT 'Done edit checks.'

EXEC sp_populate_Persons @iEmpID, @iJobID
-- PRINT 'Done sp_populate_Persons.'

EXEC sp_populate_PersonCoverage @iEmpID, @iJobID
-- PRINT 'Done sp_populate_PersonCoverage.'

EXEC sp_populate_Dependents @iEmpID, @iJobID
-- PRINT 'Done sp_populate_Dependents.'

EXEC sp_populate_DependentCoverage @iEmpID, @iJobID
-- PRINT 'Done sp_populate_DependentCoverage.'

EXEC sp_populate_BeneficiaryPercentage @iEmpID, @iJobID
-- PRINT 'Done sp_populate_BeneficiaryPercentage.'

RETURN




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

