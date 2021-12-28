SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MaxID    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MaxID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MaxID]
GO

CREATE PROCEDURE [dbo].[sp_get_MaxID]
	@intMapJobID		int,
	@vcTableName		varchar(50),
	@vcColumnName	varchar(50)

/******************************************************************
Purpose :   This stored procedure will return the current Max BeneficiaryPercentageID from Campus

Inputs  :		@intMapJobID	map job  id

Returns :   	record set

Authors :	Hung Bui	Created		08/17/2001
*******************************************************************/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @intSourceServerID 	int
DECLARE @intDestServerID 	int
DECLARE @intServerID 	int
DECLARE @intCurrentDB 	int

DECLARE @vcDirection 	varchar(3)
DECLARE @vcServerName 	varchar(30)
DECLARE @vcDatabaseName 	varchar(30)

DECLARE @vcSql 		varchar(255)

-- Get the Linked Server Information from mapJobs and mapServerAddresses
SELECT 	@vcDirection = Direction,
		@intSourceServerID = SourceServerAddressID,
		@intDestServerID = DestServerAddressID

FROM 		mapJobs

WHERE 	mapJobsID = @intmapJobID

IF UPPER(LTRIM(RTRIM(@vcDirection))) = 'IN'
	SET @intServerID = @intDestServerID
ELSE
	SET @intServerID = @intSourceServerID

SELECT 	@vcServerName = Servername, 
		@vcDatabaseName = DatabaseName,
		@intCurrentDB = CurrentDatabase

FROM 		mapServerAddresses 

WHERE 	mapServerAddressesID = @intServerID

SET @vcSql = 'SELECT ISNULL(MAX(' + @vcColumnName + '), 0) + 1 AS MaxID' + char(13)

IF @intCurrentDB = 1
	BEGIN
		SET @vcSql = @vcSql + 'FROM [dbo].[' + @vcTableName + ']'
	END
ELSE
	BEGIN
		SET @vcSql = @vcSql + 'FROM [' + @vcServerName + '].[' + @vcDatabaseName + '].[dbo].[' + @vcTableName + ']'
	END

-- PRINT @vcSql
EXEC(@vcSql)

RETURN




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

