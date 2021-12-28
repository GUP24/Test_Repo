create procedure stage.sp_br_Related_Partners_H02_Delete_Coverage_Records
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)

AS


/******************************************************************
Purpose :	This Proc will Delete Records that have Product 
			EmployerKey = 43 and 22

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		08/21/2003	Created

History:	
			Thuy Bui		10/13/2003	Modified
										The STD should not be sent for NJ or CA employees.
										If OrgField3 starts with NJ or CA, the STD record
										should not be sent.

Notes:		

Sample:

exec 	sp_br_Related_Partners_H02_Delete_Coverage_Records	35, 365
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
		INNER JOIN camProducts AS PROD 
			ON PROD.[EmployerKey] = BCP.[ProductsID]
WHERE	BCP.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('43', '22')


DELETE	DC
FROM 	DataOutBAFFDependentCoverage AS DC
		INNER JOIN camProducts AS PROD 
			ON PROD.[EmployerKey] = DC.[ProductsID]
WHERE	DC.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('43', '22')


DELETE	CP
FROM	DataOutBAFFEmployeePendingCoverage CP
		INNER JOIN camProducts AS PROD 
			ON PROD.[EmployerKey] = CP.[ProductsID]
WHERE	CP.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('43', '22')


DELETE	EC
FROM	DataOutBAFFEmployeeCoverage EC
		INNER JOIN camProducts AS PROD 
			ON PROD.[EmployerKey] = EC.[ProductsID]
WHERE	EC.[mapJobsID] = @intJobsID
AND		PROD.[EmployerKey] IN ('43', '22')


DELETE	BCP
FROM	DataOutBAFFBeneficiaryCoveragePercents AS BCP
		INNER JOIN DataOutBAFFEmployees AS E
			ON E.[PersonsID] = BCP.[PersonsID]
		INNER JOIN camProducts AS PROD 
			ON PROD.[EmployerKey] = BCP.[ProductsID]
WHERE	BCP.[mapJobsID] = @intJobsID
AND		(
			E.[OrgField3] LIKE 'CA%' OR
			E.[OrgField3] LIKE 'NJ%'
		)
AND		PROD.[EmployerKey] = '5'


DELETE	DC
FROM	DataOutBAFFDependentCoverage AS DC
		INNER JOIN DataOutBAFFEmployees AS E
			ON E.[PersonsID] = DC.[PersonsID]
		INNER JOIN camProducts AS PROD 
			ON PROD.[EmployerKey] = DC.[ProductsID]
WHERE	DC.[mapJobsID] = @intJobsID
AND		(
			E.[OrgField3] LIKE 'CA%' OR
			E.[OrgField3] LIKE 'NJ%'
		)
AND		PROD.[EmployerKey] = '5'


DELETE	CP
FROM	DataOutBAFFEmployeePendingCoverage AS CP
		INNER JOIN DataOutBAFFEmployees AS E
			ON E.[PersonsID] = CP.[PersonsID]
		INNER JOIN camProducts AS PROD 
			ON PROD.[EmployerKey] = CP.[ProductsID]
WHERE	CP.[mapJobsID] = @intJobsID
AND		(
			E.[OrgField3] LIKE 'CA%' OR
			E.[OrgField3] LIKE 'NJ%'
		)
AND		PROD.[EmployerKey] = '5'


DELETE	EC
FROM	DataOutBAFFEmployeeCoverage AS EC
		INNER JOIN DataOutBAFFEmployees AS E
			ON E.[PersonsID] = EC.[PersonsID]
		INNER JOIN camProducts AS PROD 
			ON PROD.[EmployerKey] = EC.[ProductsID]
WHERE	EC.[mapJobsID] = @intJobsID
AND		(
			E.[OrgField3] LIKE 'CA%' OR
			E.[OrgField3] LIKE 'NJ%'
		)
AND		PROD.[EmployerKey] = '5'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/*******************************************
**		Update the Trailer       ***********
*******************************************/
exec sp_BAFF_Update_Trailer_40	@intEmployersID, @intJobsID, @intFileLoadLogID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Deleting the BAFF Tables.'
			WHEN 2 THEN 'Error There was a Problem Updating the Trailer Table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
