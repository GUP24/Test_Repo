SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_CampusPersonsInfo_Sprint    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_CampusPersonsInfo_Sprint]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_CampusPersonsInfo_Sprint]
GO

CREATE PROCEDURE [dbo].[sp_get_CampusPersonsInfo_Sprint]
							@mapEmployersID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Campus Persons table

Inputs  :	@intMapJobID	mapjobid

Returns :   record set

Authors :	Hung Bui	Created		07/30/2001
			Hung Bui	Modified	06/25/2002	Clean up for 4.5 Release
*******************************************************************/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @iCurrentDatabase	int
DECLARE @iServerAddressesID	int

DECLARE @varServerName		varchar(255)
DECLARE @varDatabaseName	varchar(255)
DECLARE @varSql				varchar(8000)


-- Get the Linked Server Information from mapJobs and mapServerAddresses
EXEC sp_Util_AddLinkServer  @intMapJobID, DEFAULT, @varServerName OUTPUT, @varDatabaseName OUTPUT, @iCurrentDatabase OUTPUT, @iServerAddressesID OUTPUT

IF @iCurrentDatabase = 1
	SELECT	*
	FROM	PersonsCampus
	WHERE	mapEmployersID = @mapEmployersID
	ORDER BY	
			SSN
ELSE
	BEGIN
		SET @varSql = 
			'
			SELECT	P.*
			FROM 	[' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] AS P
					INNER JOIN Persons50 AS PM
						ON PM.[CampusPersonsID] = P.[PersonsID]
					INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] AS EL
						ON EL.EmployersLocationID = P.EmployersLocationID
					INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Employers] AS E
						ON E.EmployersID = EL.EmployersID
			WHERE 	E.EmployerKey = ''' + CAST(@mapEmployersID AS varchar) + '''
			AND		EL.LocationFlag = 0
			'

		-- PRINT @varSql
		EXEC(@varSql)
	END

RETURN







GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

