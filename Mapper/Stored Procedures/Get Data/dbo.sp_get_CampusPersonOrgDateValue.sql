SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_CampusPersonOrgDateValue    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_CampusPersonOrgDateValue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_CampusPersonOrgDateValue]
GO

CREATE PROCEDURE [dbo].[sp_get_CampusPersonOrgDateValue]
							@mapEmployersID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Campus Persons table

Inputs  :	@intMapJobID	mapjobid

Returns :   record set

Authors :	Hung Bui	Created		07/24/2002
			Hung Bui	Modified	06/19/2003	Modified
												Added customization for Sprint
*******************************************************************/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @iCurrentDatabase	int
DECLARE @iServerAddressesID	int

DECLARE @varServerName		varchar(255)
DECLARE @varDatabaseName	varchar(255)
DECLARE @varSql				varchar(3000)

DECLARE @varSPMapperData	varchar(255)


-- Get the Linked Server Information from mapJobs and mapServerAddresses
EXEC sp_Util_AddLinkServer  @intMapJobID, DEFAULT, @varServerName OUTPUT, @varDatabaseName OUTPUT, @iCurrentDatabase OUTPUT, @iServerAddressesID OUTPUT

EXEC sp_mapGetDBRegValue 	@mapEmployersID, @intMapJobID, 'Get_Change_Data_Only', @varSPMapperData OUTPUT

SET @varSPMapperData = LTRIM(RTRIM(@varSPMapperData))

IF @iCurrentDatabase = 1
	SELECT	*
	FROM	PersonOrgDateValueCampus
	WHERE	mapEmployersID = @mapEmployersID
	ORDER BY	
			PersonsID
ELSE
	BEGIN
		IF @varSPMapperData = 1
			SET @varSql = 
				'
				SELECT	ODV.*
				FROM 	PersonOrgDateValue50 AS ODVM
						INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[PersonOrgDateValue] AS ODV
							ON ODV.[PersonsID] = ISNULL(ODVM.[CampusPersonsID], 0)
						INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] AS P
							ON P.PersonsID = ODV.PersonsID
						INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] AS EL
							ON EL.EmployersLocationID = P.EmployersLocationID
						INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Employers] AS E
							ON E.EmployersID = EL.EmployersID
				WHERE 	E.EmployerKey = ''' + CAST(@mapEmployersID AS varchar) + '''
				AND		EL.LocationFlag = 0
				ORDER BY
						ODV.PersonsID
				'
		ELSE
			SET @varSql = 
				'
				SELECT	ODV.*
				FROM 	[' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[PersonOrgDateValue] AS ODV
						INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] AS P
							ON P.PersonsID = ODV.PersonsID
						INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] AS EL
							ON EL.EmployersLocationID = P.EmployersLocationID
						INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Employers] AS E
							ON E.EmployersID = EL.EmployersID
				WHERE 	E.EmployerKey = ''' + CAST(@mapEmployersID AS varchar) + '''
				AND		EL.LocationFlag = 0
				ORDER BY
						ODV.PersonsID
				'

		-- PRINT @varSql
		EXEC(@varSql)
	END

RETURN







GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

