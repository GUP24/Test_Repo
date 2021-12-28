SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_Out_FilterMapperCampusToMapper    Script Date: 4/5/2002 10:25:35 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_Out_FilterMapperCampusToMapper]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_Out_FilterMapperCampusToMapper]
GO



CREATE procedure [dbo].[sp_dt_Out_FilterMapperCampusToMapper] (	@mapEmployersId int,
			     					@mapJobsId int)
			     
/******************************************************************
Purpose :   This will move All the data from the PersonsCampus to Persons,
		PersonCoverageCampus to PersonCoverage, DependentCampus
		to Dependent, DependentCoverageCampus to DependentCoverage
		It will
		1.  Deletes the Table that is going to be loaded
		2.  Load the Info from the Campus Tables based on EmployersID
		3.  Filter Data based on what is in the mapJobsPrefs Tables

Inputs  :   	EmployersID	@mapEmployersId 
		JobID		@mapJobsId 
		
Returns :   	None

Authors :	Christopher Richards	Created
*******************************************************************/

AS

set nocount on

--DECLARE @mapEmployersID int
--DECLARE @mapJobsID int

--SET @mapEmployersID = 1
--SET @mapJobsID = 10

DECLARE @varFilterPersons 		varchar(255)
DECLARE @varFilterPersonCoverage	varchar(255)
DECLARE @varFilterDependents		varchar(255)
DECLARE @varFilterDependentCoverage	varchar(255)
DECLARE @varFilterBenCovPercents	varchar(255)
DECLARE @varWhere			varchar(2000)
DECLARE @varSQL				varchar(5000)
DECLARE @intFlagP			int
DECLARE	@intFlagPC			int
DECLARE @intFlagD			int
DECLARE @intFlagDC			int
DECLARE @intFlagBP			int
DECLARE @varJoin			varchar(1000)
DECLARE @varWhereEJ			varchar(1000)

/*Delete the old records first */
DELETE FROM Persons
WHERE 	mapEmployersID = @mapEmployersID
AND	mapJobsID = @mapJobsID

DELETE FROM PersonCoverage
WHERE 	mapEmployersID = @mapEmployersID
AND	mapJobsID = @mapJobsID

DELETE FROM Dependents
WHERE 	mapEmployersID = @mapEmployersID
AND	mapJobsID = @mapJobsID

DELETE FROM DependentCoverage
WHERE 	mapEmployersID = @mapEmployersID
AND	mapJobsID = @mapJobsID
/*
DELETE FROM BeneficiaryCoveragePercents
WHERE 	mapEmployersID = @mapEmployersID
AND	mapJobsID = @mapJobsID
*/

/*Get the Filters from the mapJobsPrefs*/
SELECT 	@varFilterPersons = OutBoundFilterPersons,
	@varFilterPersonCoverage = OutBoundFilterPersonCoverage,
	@varFilterDependents = OutBoundFilterDependents,
	@varFilterDependentCoverage = OutboundFilterDependentCoverage,
	@varFilterBenCovPercents = OutboundFilterBeneficiaryCoveragePercents
FROM mapJobsPrefs
WHERE mapJobsID = @mapJobsID


/*** Compute the Where Clause */
IF @varFilterPersons IS NOT NULL
BEGIN
	SET @varWhere = 'P.' + @varFilterPersons
	SET @intFlagP = 1
END

IF @varFilterPersonCoverage IS NOT NULL
BEGIN
	SET @intFlagPC = 1
	IF @varWhere IS NULL
		SET @varWhere = 'PC.' + @varFilterPersonCoverage
	ELSE
		SET @varWhere = @varWhere + ' AND ' + 'PC.' + @varFilterPersonCoverage
END

IF @varFilterDependents IS NOT NULL
BEGIN
	SET @intFlagD = 1
	IF @varWhere IS NULL
		SET @varWhere = 'D.' + @varFilterDependents
	ELSE
		SET @varWhere = @varWhere + ' AND ' + 'D.' + @varFilterDependents
END

IF @varFilterDependentCoverage IS NOT NULL
BEGIN
	SET @intFlagDC = 1
	IF @varWhere IS NULL
		SET @varWhere = 'DC.' + @varFilterDependentCoverage
	ELSE
		SET @varWhere = @varWhere + ' AND ' + 'DC.' + @varFilterDependentCoverage
END

IF @varFilterBenCovPercents IS NOT NULL
BEGIN
	SET @intFlagBP = 1
	IF @varWhere IS NULL
		SET @varWhere = 'BP.' + @varFilterBenCovPercents
	ELSE
		SET @varWhere = @varWhere + ' AND ' + 'BP.' + @varFilterBenCovPercents
END

IF @varWhere IS NOT NULL
	SET @varWhere = ' AND ' + @varWhere
	
/**********************************************
Compute the Join for the PERSON Table
**********************************************/
SET @varJoin = 'PersonsCampus P '
SET @varWhereEJ = 'P.mapEmployersID = ' + CONVERT(varchar(10),@mapEmployersID) -- +
			--' AND P.mapJobsID = ' + CONVERT(varchar(10),@mapJobsID)
IF @intFlagPC = 1 
BEGIN
	SET @varJoin = @varJoin + ' INNER JOIN PersonCoverageCampus PC ON P.PersonsID = PC.PersonsID'
	SET @varWhereEJ = @varWhereEJ + ' AND PC.mapEmployersID = ' + CONVERT(varchar(10),@mapEmployersID) -- +
			-- ' AND PC.mapJobsID = ' + CONVERT(varchar(10),@mapJobsID)
END
IF @intFlagD = 1
BEGIN
	SET @varJoin = @varJoin + ' INNER JOIN DependentsCampus D ON P.PersonsID = D.PersonsID'
	SET @varWhereEJ = @varWhereEJ + ' AND D.mapEmployersID = ' + CONVERT(varchar(10),@mapEmployersID) -- +
			-- ' AND D.mapJobsID = ' + CONVERT(varchar(10),@mapJobsID)
END	
IF @intFlagDC = 1
BEGIN
	IF @intFlagPC = 1
		SET @varJoin = @varJoin + ' INNER JOIN DependentCoverageCampus DC ON PC.PersonsCoverageID = DC.PersonsCoverageID'
	ELSE
	IF @intFlagD = 1
		SET @varJoin = @varJoin + ' INNER JOIN DependentCoverageCampus DC ON D.DependentsID = DC.DependentsID'
	ELSE
	BEGIN
		SET @varJoin = @varJoin + ' INNER JOIN PersonCoverageCampus PC ON P.PersonsID = PC.PersonsID
						INNER JOIN DependentCoverageCampus DC ON PC.PersonsCoverageID = DC.PersonsCoverageID'
	END
	SET @varWhereEJ = @varWhereEJ + ' AND DC.mapEmployersID = ' + CONVERT(varchar(10),@mapEmployersID) -- +
			-- ' AND DC.mapJobsID = ' + CONVERT(varchar(10),@mapJobsID)	
END
IF @intFlagBP = 1
BEGIN
	IF @intFlagPC = 1 AND @intFlagD = 1
		SET @varJoin = @varJoin + ' INNER JOIN BeneficiaryCoveragePercentsCampus BP ON D.DependentsID = BP.DependentsID AND PC.PersonsCoverageID = BP.PersonsCoverageID'
	ELSE
	IF @intFlagPC = 0 and @intFlagD = 1
	BEGIN
		SET @varJoin = @varJoin + ' INNER JOIN PersonCoverageCampus PC ON P.PersonsID = PC.PersonsID
						INNER JOIN BeneficiaryCoveragePercentsCampus BP ON D.DependentsID = BP.DependentsID AND PC.PersonsCoverageID = BP.PersonsCoverageID'
	END
	ELSE
	IF @intFlagPC = 1 and @intFlagD = 0
	BEGIN
		SET @varJoin = @varJoin + ' INNER JOIN DependentsCampus D ON P.PersonsID = D.PersonsID
						INNER JOIN BeneficiaryCoveragePercentsCampus BP ON D.DependentsID = BP.DependentsID AND PC.PersonsCoverageID = BP.PersonsCoverageID'		
	END
	ELSE
	BEGIN	
		SET @varJoin = @varJoin + ' INNER JOIN PersonCoverageCampus PC ON P.PersonsID = PC.PersonsID
						INNER JOIN DependentsCampus D ON P.PersonsID = D.PersonsID
						INNER JOIN BeneficiaryCoveragePercentsCampus BP ON D.DependentsID = BP.DependentsID AND PC.PersonsCoverageID = BP.PersonsCoverageID'		
	END
	SET @varWhereEJ = @varWhereEJ + ' AND BP.mapEmployersID = ' + CONVERT(varchar(10),@mapEmployersID) -- +
			-- ' AND BP.mapJobsID = ' + CONVERT(varchar(10),@mapJobsID)
END		
	

/**********************************************
Insert the Data in the Persons Table
**********************************************/
SET @varSQL =
'INSERT INTO Persons
SELECT DISTINCT P.*
FROM ' + @varJoin + 
' WHERE ' + @varWhereEJ + @varWhere
--print @varSQL
Exec(@varSQL)

UPDATE Persons
SET mapJobsID = @mapJobsID
WHERE mapJobsID = -1

/*********************************************
Create the Join for the PersonCoverage Table
*********************************************/
IF @intFlagPC IS NULL
BEGIN
	SET @varJoin = @varJoin + ' INNER JOIN PersonCoverageCampus PC ON P.PersonsID = PC.PersonsID'	
	SET @varWhereEJ = @varWhereEJ + ' AND PC.mapEmployersID = ' + CONVERT(varchar(10),@mapEmployersID) -- +
			-- ' AND PC.mapJobsID = ' + CONVERT(varchar(10),@mapJobsID)
END	
/**********************************************
Insert the Data in the PersonCoverage Table
**********************************************/
SET @varSQL =
'INSERT INTO PersonCoverage
SELECT DISTINCT PC.*
FROM ' + @varJoin + 
' WHERE ' + @varWhereEJ + @varWhere
--print @varSQL
Exec(@varSQL)

UPDATE PersonCoverage
SET mapJobsID = @mapJobsID
WHERE mapJobsID = -1



/*********************************************
Create the Join for the Dependents Table
*********************************************/
IF @intFlagD IS NULL
BEGIN
	SET @varJoin = @varJoin + ' INNER JOIN DependentsCampus D ON P.PersonsID = D.PersonsID'	
	SET @varWhereEJ = @varWhereEJ + ' AND D.mapEmployersID = ' + CONVERT(varchar(10),@mapEmployersID) -- +
			-- ' AND D.mapJobsID = ' + CONVERT(varchar(10),@mapJobsID)
END
/**********************************************
Insert the Data in the Dependents Table
**********************************************/
SET @varSQL =
'INSERT INTO Dependents
SELECT DISTINCT D.*
FROM ' + @varJoin + 
' WHERE ' + @varWhereEJ + @varWhere
--print @varSQL
Exec(@varSQL)

UPDATE Dependents
SET mapJobsID = @mapJobsID
WHERE mapJobsID = -1


/*********************************************
Create the Join for the DependentCoverage Table
*********************************************/
IF @intFlagDC IS NULL
BEGIN
	IF @intFlagPC = 1
		SET @varJoin = @varJoin + ' INNER JOIN DependentCoverageCampus DC ON PC.PersonsCoverageID = DC.PersonsCoverageID'
	ELSE
	IF @intFlagD = 1
		SET @varJoin = @varJoin + ' INNER JOIN DependentCoverageCampus DC ON D.DependentsID = DC.DependentsID'
	ELSE
	BEGIN
		SET @varJoin = @varJoin + ' INNER JOIN PersonCoverageCampus PC ON P.PersonsID = PC.PersonsID
						INNER JOIN DependentCoverageCampus DC ON PC.PersonsCoverageID = DC.PersonsCoverageID'
	END
	SET @varWhereEJ = @varWhereEJ + ' AND DC.mapEmployersID = ' + CONVERT(varchar(10),@mapEmployersID) -- +
			-- ' AND DC.mapJobsID = ' + CONVERT(varchar(10),@mapJobsID)
END

/**********************************************
Insert the Data in the DependentCoverage Table
**********************************************/
SET @varSQL =
'INSERT INTO DependentCoverage
SELECT DISTINCT DC.*
FROM ' + @varJoin + 
' WHERE ' + @varWhereEJ + @varWhere
--print @varSQL
Exec(@varSQL)

UPDATE DependentCoverage
SET mapJobsID = @mapJobsID
WHERE mapJobsID = -1

/*********************************************************
Create the Join for the BeneficiaryCoveragePercents Table
*********************************************************/
IF @intFlagBP IS NULL
BEGIN
	IF @intFlagPC = 1 AND @intFlagD = 1
		SET @varJoin = @varJoin + ' INNER JOIN BeneficiaryCoveragePercentsCampus BP ON D.DependentsID = BP.DependentsID AND PC.PersonsCoverageID = BP.PersonsCoverageID'
	ELSE
	IF @intFlagPC = 0 and @intFlagD = 1
	BEGIN
		SET @varJoin = @varJoin + ' INNER JOIN PersonCoverageCampus PC ON P.PersonsID = PC.PersonsID
						INNER JOIN BeneficiaryCoveragePercentsCampus BP ON D.DependentsID = BP.DependentsID AND PC.PersonsCoverageID = BP.PersonsCoverageID'
	END
	ELSE
	IF @intFlagPC = 1 and @intFlagD = 0
	BEGIN
		SET @varJoin = @varJoin + ' INNER JOIN DependentsCampus D ON P.PersonsID = D.PersonsID
						INNER JOIN BeneficiaryCoveragePercentsCampus BP ON D.DependentsID = BP.DependentsID AND PC.PersonsCoverageID = BP.PersonsCoverageID'		
	END
	ELSE
	BEGIN	
		SET @varJoin = @varJoin + ' INNER JOIN PersonCoverageCampus PC ON P.PersonsID = PC.PersonsID
						INNER JOIN DependentsCampus D ON P.PersonsID = D.PersonsID
						INNER JOIN BeneficiaryCoveragePercentsCampus BP ON D.DependentsID = BP.DependentsID AND PC.PersonsCoverageID = BP.PersonsCoverageID'		
	END
	SET @varWhereEJ = @varWhereEJ + ' AND BP.mapEmployersID = ' + CONVERT(varchar(10),@mapEmployersID) -- +
			-- ' AND BP.mapJobsID = ' + CONVERT(varchar(10),@mapJobsID)
END		

/**********************************************************
Insert the Data in the BeneficiaryCoveragePercents Table
**********************************************************/
/* BP
SET @varSQL =
'INSERT INTO BeneficiaryCoveragePercents
SELECT DISTINCT BP.*
FROM ' + @varJoin + 
' WHERE ' + @varWhereEJ + @varWhere
--print @varSQL
Exec(@varSQL)

*/


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

