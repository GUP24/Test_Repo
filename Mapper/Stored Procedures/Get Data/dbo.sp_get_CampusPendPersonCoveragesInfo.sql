SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_CampusPendPersonCoveragesInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_CampusPendPersonCoveragesInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_CampusPendPersonCoveragesInfo]
GO


CREATE PROCEDURE [dbo].[sp_get_CampusPendPersonCoveragesInfo]
							@mapEmployersID	int,
							@intMapJobID	int,
							@intPrintSQLOnly int = 0

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Campus PendingPersCoverage table

Inputs  :	@intMapJobID	mapjobid

Returns :   record set

Authors :	Hung Bui	Created		01/04/2002
			Hung Bui	Modified	06/25/2002	Clean up for 4.5 Release
			
			R. Collins	Modified	04/20/2005	Corrected Where clause on EmployerKey to use single quotes
												Added Debug intPrintSQLOnly parameter
*******************************************************************/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @iCurrentDatabase	int
DECLARE @iServerAddressesID	int

DECLARE @varServerName	varchar(255)
DECLARE @varDatabaseName	varchar(255)
DECLARE @varSql		varchar(8000)

-- Get the Linked Server Information from mapJobs and mapServerAddresses
EXEC sp_Util_AddLinkServer  @intMapJobID, DEFAULT, @varServerName OUTPUT, @varDatabaseName OUTPUT, @iCurrentDatabase OUTPUT, @iServerAddressesID OUTPUT

IF @iCurrentDatabase = 1
	SELECT	[PersonsCoverageID]
	FROM	PendPersonCoverageCampus
	WHERE	mapEmployersID = @mapEmployersID
	AND		mapJobsID = @intMapJobID
	ORDER BY	
			PersonsCoverageID
ELSE
	BEGIN
		SET @varSql = 
			'SELECT APC.[PersonsCoverageID]
			FROM 	[' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[PendingPersCoverage] AS APC
					INNER JOIN [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Employers] AS E ON E.EmployersID = APC.EmployersID
			WHERE 	E.EmployerKey = ''' + CAST(@mapEmployersID AS varchar) + ''''

		
		IF @intPrintSQLOnly = 0
			BEGIN
				EXEC (@varSql)
			END
		ELSE
			BEGIN
				PRINT (@varSql)
			END
	END

	
RETURN










GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

