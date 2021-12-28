CREATE PROCEDURE stage.sp_get_CampusPersonsInfo
							@mapEmployersID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Campus Persons table

Inputs  :	@intMapJobID	mapjobid

Returns :   record set

Authors :	Hung Bui	Created		07/30/2001
			Hung Bui	Modified	06/25/2002	Clean up for 4.5 Release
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
	FROM	PersonsCampus
	WHERE	mapEmployersID = @mapEmployersID
	ORDER BY	
			SSN
ELSE
	BEGIN
		IF @varSPMapperData = 1
			SET @varSql = 
				'
				SELECT	P.*
				FROM 	Persons50 AS PM
						INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] AS P
							ON P.[PersonsID] = ISNULL(PM.[CampusPersonsID], 0)
						INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] AS EL
							ON EL.EmployersLocationID = P.EmployersLocationID
						INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Employers] AS E
							ON E.EmployersID = EL.EmployersID
				WHERE 	E.EmployerKey = ''' + CAST(@mapEmployersID AS varchar) + '''
				AND		EL.LocationFlag = 0
				'
		ELSE
			SET @varSql = 
				'
				SELECT	P.*
				FROM 	[' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] AS P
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








go
dba.stagetodbo
go
