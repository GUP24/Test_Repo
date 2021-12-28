CREATE PROCEDURE [Stage].[sp_BAFF_Delete_Terminated_Employee_50]
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)

AS


/******************************************************************
Purpose :	This Proc will Delete Records that have eePersonsStatusID = 1

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		04/24/2003

History:	
		Richard Collins		05/24/2004
		Created from sp_BAFF_Delete_Terminated_Employee
 		to work with BAFF 5.0
Notes:		

Sample:

exec 	sp_BAFF_Delete_Terminated_Employee_50	35, 365
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intValue		int
DECLARE	@varDate		varchar(5)
DECLARE	@varReturn		varchar(50)
DECLARE	@dteForSP		datetime

DECLARE	@intFileLoadLogID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 35
	SET @intJobsID 				= 365
*/

--Get the File Load Log
SELECT	TOP 1 @intFileLoadLogID = mapFileLoadLogID
FROM	DataOutBAFFEmployees
WHERE	mapJobsID = @intJobsID


/*******************************************
**		Start the Delete       *************
*******************************************/
DELETE	BCP
FROM	DataOutBAFFBeneficiaryCoveragePercents AS BCP
		INNER JOIN DataOutBAFFEmployees AS E ON E.[PersonsMapperID] = BCP.[PersonsMapperID]
WHERE	BCP.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = 1


DELETE	DC
FROM 	DataOutBAFFDependentCoverage AS DC
		INNER JOIN DataOutBAFFEmployees 	AS E ON E.[PersonsMapperID] = DC.[PersonsMapperID]
WHERE	DC.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = 1


DELETE	D
FROM	DataOutBAFFDependents AS D
		INNER JOIN DataOutBAFFEmployees 	AS E ON E.[PersonsMapperID] = D.[PersonsMapperID]
WHERE	D.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = 1


DELETE	CP
FROM	DataOutBAFFEmployeePendingCoverage CP
		INNER JOIN DataOutBAFFEmployees 	AS E ON E.[MapperID] = CP.[MapperID]
WHERE	CP.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = 1


DELETE	EC
FROM	DataOutBAFFEmployeeCoverage EC
		INNER JOIN DataOutBAFFEmployees 	AS E ON E.[MapperID] = EC.[MapperID]
WHERE	EC.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = 1


DELETE	E
FROM	DataOutBAFFEmployees E
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] = 1


/*******************************************
**		Update the Trailer       ***********
**  	Works now for BAFF 5.0 - RWC
*******************************************/
exec sp_BAFF_Update_Trailer_50	@intEmployersID, @intJobsID, @intFileLoadLogID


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
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN
GO
DBA.StagetoDBO
GO