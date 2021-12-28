SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_CampusBenPctInfo    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_CampusBenPctInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_CampusBenPctInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_CampusBenPctInfo]
	@mapEmployersID	int,
	@intMapJobID		int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Campus BeneficiaryPercentage table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		08/17/2001
			Hung Bui	Modified	06/25/2002	Clean up for 4.5 release
			Thuy Bui	03/10/2005	Put quote around Employers.EmployerKey because it is a text field
*******************************************************************/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @iCurrentDatabase	int
DECLARE @iServerAddressesID	int

DECLARE @varServerName	varchar(255)
DECLARE @varDatabaseName	varchar(255)
DECLARE @varSql		varchar(3000)

-- Get the Linked Server Information from mapJobs and mapServerAddresses
EXEC sp_Util_AddLinkServer  @intMapJobID, DEFAULT, @varServerName OUTPUT, @varDatabaseName OUTPUT, @iCurrentDatabase OUTPUT, @iServerAddressesID OUTPUT

IF @iCurrentDatabase = 1
	SELECT	*
	FROM	BeneficiaryCoveragePercentsCampus
	WHERE	mapEmployersID = @mapEmployersID
	ORDER BY	
			DependentsID
ELSE
	BEGIN
		SET @varSql = 
			'
			SELECT	BCP.*
			FROM 	[' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Dependents] AS D
					INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[BeneficiaryCoveragePercents] AS BCP
						ON D.[DependentsID] = BCP.[DependentsID]
					INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] AS P
						ON D.[PersonsID] = P.[PersonsID]
					INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[EmployersLocation] AS EL
						ON P.[EmployersLocationID] = EL.[EmployersLocationID]
					INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Employers] AS E
						ON E.[EmployersID] = EL.[EmployersID]
			WHERE 	E.[EmployerKey] = ''' + CAST(@mapEmployersID AS varchar) + ''''

		-- PRINT @varSql
		EXEC(@varSql)
	END


RETURN




GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

