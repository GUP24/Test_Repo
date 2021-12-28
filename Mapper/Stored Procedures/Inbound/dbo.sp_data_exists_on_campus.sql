SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_data_exists_on_campus    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_data_exists_on_campus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_data_exists_on_campus]
GO

CREATE procedure [dbo].[sp_data_exists_on_campus]
	@mapEmployersId 	int,
	@mapJobsId 		int,
	@vcTable		varchar(50),
	@vcWhere		varchar(255),
	@vcRetField		varchar(50)
			     
/******************************************************************
Purpose :   This will check to see if data is already exists in Campus
Inputs  :   	EmployersId		@mapEmployersId 
		JobID			@mapJobsId
		Table Name		@vcTable
		Where Clause		@vcWhere
		
Returns :   	0			Not Found
		1			Found

Authors :	Hung Bui		Created		09/19/2001
*******************************************************************/

AS

set nocount on

DECLARE @varServerName 		varchar(255)
DECLARE @varDatabaseName 		varchar(255)
DECLARE @intCurrentDatabase 		int
DECLARE @varSql			varchar(2000)	/* Store SQL string to execute */
DECLARE @intServerAddressesID	int

/* Get the Linked Server Information from mapJobs and mapServerAddresses*/
exec sp_Util_AddLinkServer  @mapJobsID, DEFAULT ,@varServerName OUTPUT,@varDatabaseName OUTPUT,@intCurrentDatabase OUTPUT, @intServerAddressesID OUTPUT

/* Insert the Persons Records from the Campus into the Clone (This Database) */
SET @varSql = 'SELECT	'  + @vcRetField + '
		FROM 		[' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[' + @vcTable + ']
		WHERE 	' + @vcWhere

-- PRINT @varSql
EXEC(@varSql)

RETURN





GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

