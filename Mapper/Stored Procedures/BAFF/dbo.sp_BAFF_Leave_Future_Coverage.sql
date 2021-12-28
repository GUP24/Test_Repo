CREATE PROCEDURE Stage.sp_BAFF_Leave_Future_Coverage
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will DELETE All Current / and Old Coverages

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		7/19/2002

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int
DECLARE @varLSPrefix			varchar(500)
DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 54
	SET 	@intJobsID 			= 211
*/

SET NOCOUNT ON

DELETE 
FROM 	DataOutBAFFBeneficiaryCoveragePercents
WHERE	mapJobsID = @intJobsID

DELETE 
FROM 	DataOutBAFFCOBCoverage
WHERE	mapJobsID = @intJobsID

DELETE 
FROM 	DataOutBAFFDependentAdditionalInfo
WHERE	mapJobsID = @intJobsID

DELETE 
FROM 	DataOutBAFFDependentCoverage
WHERE	mapJobsID = @intJobsID

DELETE 
FROM 	DataOutBAFFDependents
WHERE	mapJobsID = @intJobsID

DELETE 
FROM 	DataOutBAFFDependentTerminationCoverage
WHERE	mapJobsID = @intJobsID

DELETE 
FROM 	DataOutBAFFSalaryIllustration
WHERE	mapJobsID = @intJobsID

DELETE 
FROM 	DataOutBAFFOrgField

DELETE
FROM	DataOutBAFFEmployeeCoverage
WHERE	mapJobsID = @intJobsID
AND		CAST(CoverageChangeDate as datetime) <= GetDate()


DELETE
FROM	DataOutBAFFEmployeeTerminationCoverage
WHERE	mapJobsID = @intJobsID

DELETE
FROM	DataOutBAFFEmployeePendingCoverage
WHERE	mapJobsID = @intJobsID
AND		CAST(CoverageChangeDate as datetime) <= GetDate()

CREATE TABLE #tmpP
	(
	PersonsID	int
	)
	
INSERT INTO #tmpP
SELECT	DISTINCT
		PersonsID
FROM	DataOutBAFFEmployeeCoverage
WHERE	mapJobsID = @intJobsID

INSERT INTO #tmpP
SELECT	DISTINCT
		PersonsID
FROM	DataOutBAFFEmployeePendingCoverage
WHERE	mapJobsID = @intJobsID


DELETE 	DO
FROM 	DataOutBAFFEmployees DO
		LEFT JOIN #tmpP T ON DO.PersonsID = T.PersonsID
WHERE	T.PersonsID IS NULL

DROP TABLE #tmpP


/**************************************************
Update the Trailer information
**************************************************/
exec sp_BAFF_Update_Trailer_45	@intEmployersID, 
								@intJobsID, 
								0

IF @@ERROR != 0 
	BEGIN
	SET @intError = 1
	GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
DBA.StagetoDBO
GO