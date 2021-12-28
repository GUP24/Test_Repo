/****** Object:  Stored Procedure dbo.sp_Report_Demographic_Changes_Report    Script Date: 2002-05-23 4:36:45 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Report_Error_Coverage_500xx]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Report_Error_Coverage_500xx]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Report_Demographic_Changes_Report    Script Date: 2002-05-23 4:36:45 PM ******/
create procedure [dbo].[sp_Report_Error_Coverage_500xx]	
															(
															@intEmployersID	AS int,
															@intJobsID		AS int
															)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			6/26/2003
** AUTHOR: 					Christopher Richards
** PURPOSE: 				To give client a report of the demographic data changes
**
** MODIFICATION HISTORY:	R.Collins		08/24/2005	
**							Replaced Trunc. with Delete From per TD #4018
**
**							R.Collins		07/78/2008
**							Removed Linked Server & Dynamic SQL
**
*/

set nocount on

DECLARE	@intmapFileLoadLogID	int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)
DECLARE	@intCount				int
DECLARE	@intError				int
DECLARE	@intErrorExist			int

/*
	DECLARE @intmapEmployersID int
	DECLARE @intmapJobsID		int
	SET @intmapEmployersID = $		
	SET @intmapJobsID = $	
*/

SET	@intErrorExist = 0

-- Clean out old data
DELETE FROM mapChangesReport


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
--exec sp_Util_AddLinkServer  	@intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

--IF @intLSCurrentDatabase = 1
	SET @varLSPrefix = ''
--ELSE	
--	SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'
	

/*************************************************************************
mapLogChanges TABLE

*************************************************************************/
--See if there are Error 50010

/*********************************
		50010
*********************************/
SET		@intError = 50010

SELECT	@intCount = Count(*)
FROM	mapErrors
WHERE	mapJobsID = @intJobsID
AND		mapErrorCodesID = @intError

IF		@intCount > 0
		BEGIN
		
		--Set the Val that Erorrs Exist
		SET	@intErrorExist = 1
		
		SELECT	mapErrorCodesID,
				ErrorName
		FROM	mapErrorCodes
		WHERE	mapErrorCodesID = @intError
		
		


		SELECT	DISTINCT 
				E.Name as [Employer Name],
				P.SSN,
				P.FirstName,
				P.LastName,
				EC.ProductsID,
				EC.BillingCode as [BillingCode on File],
				PC.BillingCode as [BillingCode on Campus]
				
		FROM	mapErrors AS me
				INNER JOIN BAFFInEmployeeCoverage EC 
							ON me.RecordID = EC.RecordID
				INNER JOIN PersonsCampus AS P 
							ON EC.SSN = P.SSN
				INNER JOIN camEmployers AS E
							ON P.EmployersID = E.EmployersID
				INNER JOIN PersonCoverageCampus PC
							ON P.PersonsID = PC.PersonsID
				INNER JOIN camProducts PROD
							ON PC.ProductsID = PROD.ProductsID
							AND EC.ProductsID = ISNULL(PROD.EmployerKey,'')
		WHERE	me.mapJobsID = @intJobsID
		AND		me.mapErrorCodesID = @intError 
		AND		PROD.EmployerKey IS NOT NULL
		AND		ISNUMERIC(PROD.EmployerKey) = 1

		ORDER BY
				E.Name,
				P.SSN
				

		

	END
	
/*********************************
		50011
*********************************/
SET		@intError = 50011

SELECT	@intCount = Count(*)
FROM	mapErrors
WHERE	mapJobsID = @intJobsID
AND		mapErrorCodesID = @intError

IF		@intCount > 0
		BEGIN
		
		--Set the Val that Erorrs Exist
		SET	@intErrorExist = 1
		
		SELECT	mapErrorCodesID,
				ErrorName
		FROM	mapErrorCodes
		WHERE	mapErrorCodesID = @intError
		
		


		SELECT	DISTINCT 
				E.Name as [Employer Name],
				P.SSN,
				P.FirstName,
				P.LastName,
				EC.ProductsID
				
		FROM	mapErrors AS me
				INNER JOIN BAFFInEmployeeCoverage EC 
							ON me.RecordID = EC.RecordID
				INNER JOIN PersonsCampus AS P 
							ON EC.SSN = P.SSN
				INNER JOIN camEmployers AS E
							ON P.EmployersID = E.EmployersID
		WHERE	me.mapJobsID = @intJobsID 
		AND		me.mapErrorCodesID = @intError 

		ORDER BY
				E.Name,
				P.SSN
				


	END
	
/*********************************
		50012
*********************************/

SET		@intError = 50012

SELECT	@intCount = Count(*)
FROM	mapErrors
WHERE	mapJobsID = @intJobsID
AND		mapErrorCodesID = @intError

IF		@intCount > 0
		BEGIN
		
		--Set the Val that Erorrs Exist
		SET	@intErrorExist = 1
		
		SELECT	mapErrorCodesID,
				ErrorName
		FROM	mapErrorCodes
		WHERE	mapErrorCodesID = @intError
		
		
		SELECT	DISTINCT 
				EC.PCPName2 AS [Dealership Name],
				EC.SSN,
				EC.PCPName1 AS [Name],
				EC.BillingCode,
				EC.ProductsID,
				EC.CoverageBeginDate,
				EC.CoverageEndDate
				
		FROM	mapErrors AS me
				INNER JOIN ArchiveBAFFInEmployeeCoverage EC 
							ON me.RecordID = EC.RecordID
		WHERE	me.mapJobsID = @intJobsID
		AND		me.mapErrorCodesID = @intError
		
		ORDER BY
				EC.PCPName2,
				EC.SSN
				

	END

/*********************************
		50013
*********************************/
SET		@intError = 50013

SELECT	@intCount = Count(*)
FROM	mapErrors
WHERE	mapJobsID = @intJobsID
AND		mapErrorCodesID = @intError

IF		@intCount > 0
		BEGIN
		
		--Set the Val that Erorrs Exist
		SET	@intErrorExist = 1
		
		SELECT	mapErrorCodesID,
				ErrorName
		FROM	mapErrorCodes
		WHERE	mapErrorCodesID = @intError
		
		

		SELECT	DISTINCT 
				E.Name as [Employer Name],
				P.SSN,
				P.FirstName,
				P.LastName,
				EC.ProductsID
				
		FROM	mapErrors AS me
				INNER JOIN BAFFInEmployeeCoverage EC 
							ON me.RecordID = EC.RecordID
				INNER JOIN PersonsCampus AS P 
							ON EC.SSN = P.SSN
				INNER JOIN camEmployers AS E
							ON P.EmployersID = E.EmployersID
		WHERE	me.mapJobsID = @intJobsID
		AND		me.mapErrorCodesID = @intError 

		ORDER BY
				E.Name,
				P.SSN
				


	END
	
/*********************************
		50014
*********************************/
SET		@intError = 50014

SELECT	@intCount = Count(*)
FROM	mapErrors
WHERE	mapJobsID = @intJobsID
AND		mapErrorCodesID = @intError

IF		@intCount > 0
		BEGIN
		
		--Set the Val that Erorrs Exist
		SET	@intErrorExist = 1
		
		SELECT	mapErrorCodesID,
				ErrorName
		FROM	mapErrorCodes
		WHERE	mapErrorCodesID = @intError
		
		

		SELECT	DISTINCT 
				E.Name as [Employer Name],
				P.SSN,
				P.FirstName,
				P.LastName,
				EC.ProductsID,
				EC.BillingCode as [BillingCode on File]
				
		FROM	mapErrors AS me
				INNER JOIN BAFFInEmployeeCoverage EC 
							ON me.RecordID = EC.RecordID
				INNER JOIN PersonsCampus AS P 
							ON EC.SSN = P.SSN
				INNER JOIN camEmployers AS E
							ON P.EmployersID = E.EmployersID
		WHERE	me.mapJobsID = @intJobsID
		AND		me.mapErrorCodesID = @intError

		ORDER BY
				E.Name,
				P.SSN

	END
	

		--Set the Val that Erorrs Exist
IF	@intErrorExist = 0
	SELECT	'No Detailed Error Information'
		


END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
