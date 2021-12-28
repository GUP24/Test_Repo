CREATE PROCEDURE stage.sp_Update_Mapper_Data_SOM_M02
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		Created		01/25/2006

History:	Thuy Bui		04/17/2006	Mapper will update InfoField 2 in Campus from the this file, only if it is null in Campus.

			Thuy Bui		04/25/2006	Use ConsolidatedPendingPersCoverage50 to check to see if a AppPersonCoverage & 
										PendingPersCoverage's record is already existed on Campus

Notes:		
			Inclusion and Exclusion Criteria
			This interface will only INSERT EC, DE and BP records.  This interface will not UPDATE EC, DE and BP records.  
			This interface will not INSERT EM records.
			The interface will only update one field on the EM record - InfoField2 and no other fields will be updated.
			If the employee does not already exist in Campus, or if the employee is terminated in Campus or in an 
			ineligible class (ClassID 50), then error out the entire set of records e.g. EM, EC, DE and BP.
			If the assignment date of any EC record is greater on the file than in Campus, then error out the set of EC 
			records.
			No opt-out elections will be sent.

			AppDependentCoverage50
			AppPersonCoverage50   
			BeneficiaryCoveragePercents50
			--	ConsolidatedPendingPersCoverage50
			--	DependentCOBCoverage50           
			--	DependentCoverage50              
			--	DependentCoverageProductOption50 
			Dependents50                         
			DependentsAdditionalInfo50           
			--	NextYearSalaries50               
			--	PendingPersCoverage50            
			PersonAdditionalInfo50               
			--	PersonCOBCoverage50              
			--	PersonCoverage50                 
			PersonInfoValue50                    
			PersonOrgDateValue50                 
			PersonOrgValue50                     
			Persons50                            
			--	PersonSalaryIllustration50       
			PersonSalaryValue50                  
			--	PersonsLevelCoverage50   
			
			We need to put the bad data into a BAFF ACCESS file for end user.
			This is accomplish by putting the bad data into appropriate Archive BAFF tables for job
			"SOM M02 BAFF Error Data - [OUT] - [839]" uses to write bad data to a BAFF Access file.

Sample:

exec 	sp_Update_Mapper_Data_SOM_M02 86, 836
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE	@varErrorType 			as char(1)
DECLARE	@intInternalReview 		as int
DECLARE	@intExternalReview 		as int

DECLARE	@intEncounteredError	as int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 86
	SET @intJobsID 				= 836
*/

SET	@intEncounteredError = 0


/******************************************************************
		This interface will not update EC, DE, and BP records
*******************************************************************/
UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	AppDependentCoverage50 AS PM
		INNER JOIN DependentCoverageCampus AS PC	ON 	PC.[mapJobsID] 				= 	PM.[mapJobsID]
													AND	PC.[DependentCoveragesID] 	= 	PM.[CampusDependentCoveragesID]
													AND	PC.[DependentsID] 			= 	PM.[CampusDependentsID]
													AND	PC.[PersonsCoverageID] 		= 	PM.[CampusPersonsCoverageID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusDependentCoveragesID] 	IS 	NOT NULL
AND		PM.[CampusDependentsID] 			IS 	NOT NULL
AND		PM.[CampusPersonsCoverageID] 		IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	AppPersonCoverage50 AS PM
		INNER JOIN PersonCoverageCampus AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
												AND	PC.[EmployersID] 	= 	PM.[EmployersID]
												AND	PC.[PersonsID] 		= 	PM.[CampusPersonsID]
												AND	PC.[PersonsCoverageID] 	= 	PM.[CampusPersonsCoverageID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusPersonsID] 	IS 	NOT NULL
AND		PM.[CampusPersonsCoverageID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	BeneficiaryCoveragePercents50 AS PM
		INNER JOIN BeneficiaryCoveragePercentsCampus AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
															AND	PC.[EmployersID] 	= 	PM.[EmployersID]
															AND	PC.[PersonsID] 		= 	PM.[CampusPersonsID]
															AND	PC.[DependentsID] 	= 	PM.[CampusDependentsID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusPersonsID] 	IS 	NOT NULL
AND		PM.[CampusDependentsID] IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	Dependents50 AS PM
		INNER JOIN DependentsCampus AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
											AND	PC.[EmployersID] 	= 	PM.[EmployersID]
											AND	PC.[PersonsID] 		= 	PM.[CampusPersonsID]
											AND	PC.[DependentsID] 	= 	PM.[CampusDependentsID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusPersonsID] 	IS 	NOT NULL
AND		PM.[CampusDependentsID] IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	DependentsAdditionalInfo50 AS PM
		INNER JOIN DependentsAdditionalInfoCampus AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
														AND	PC.[EmployersID] 	= 	PM.[EmployersID]
														AND	PC.[DependentsID] 	= 	PM.[CampusDependentsID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusDependentsID] IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	PersonAdditionalInfo50 AS PM
		INNER JOIN PersonAdditionalInfoCampus AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
													AND	PC.[EmployersID] 	= 	PM.[EmployersID]
													AND	PC.[PersonsID] 		= 	PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusPersonsID] 	IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


/*
		The interface will only update one field on the EM record - InfoField2 and no other fields will be updated.
*/
UPDATE	PM
SET		[InfoField1] 	= 	PC.[InfoField1],
		[InfoField2]	=
			CASE
				WHEN PC.[InfoField2] IS NOT NULL THEN PC.[InfoField2]
				ELSE PM.[InfoField2]
			END,
		[InfoField3] 	= 	PC.[InfoField3],
		[InfoField4] 	= 	PC.[InfoField4],
		[InfoField5] 	= 	PC.[InfoField5],
		[InfoField6] 	= 	PC.[InfoField6],
		[InfoField7] 	= 	PC.[InfoField7],
		[InfoField8] 	= 	PC.[InfoField8]
FROM	PersonInfoValue50 AS PM
		INNER JOIN PersonInfoValueCampus AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
												AND	PC.[EmployersID] 	= 	PM.[EmployersID]
												AND	PC.[PersonsID] 		= 	PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusPersonsID] 	IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	PersonOrgDateValue50 AS PM
		INNER JOIN PersonOrgDateValueCampus AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
													AND	PC.[EmployersID] 	= 	PM.[EmployersID]
													AND	PC.[PersonsID] 		= 	PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusPersonsID] 	IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	PersonOrgValue50 AS PM
		INNER JOIN PersonOrgValueCampus AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
												AND	PC.[EmployersID] 	= 	PM.[EmployersID]
												AND	PC.[PersonsID] 		= 	PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusPersonsID] 	IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	Persons50 AS PM
		INNER JOIN PersonsCampus AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
										AND	PC.[EmployersID] 	= 	PM.[EmployersID]
										AND	PC.[PersonsID] 		= 	PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusPersonsID] 	IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


UPDATE	PM
SET		[ChangeFlag] 	= 	'P'
FROM	PersonSalaryValue50 AS PM
		INNER JOIN PersonSalaryValueCampus AS PC	ON 	PC.[mapJobsID] 		= 	PM.[mapJobsID]
													AND	PC.[EmployersID] 	= 	PM.[EmployersID]
													AND	PC.[PersonsID] 		= 	PM.[CampusPersonsID]
WHERE	PM.[mapJobsID] 			= 	@intJobsID
AND		PM.[CampusPersonsID] 	IS 	NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


UPDATE 	PC
SET 	CampusPersonsCoverageID = PCC.PersonsCoverageID, 
		[ChangeFlag] 	= 	'P'
FROM 	AppPersonCoverage50 AS PC 
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PCC ON 	PC.mapJobsID 				= 	PCC.mapJobsID
															AND PC.CampusPersonsID 			= 	PCC.PersonsID
															AND PC.CampusPersonsCoverageID 	= 	PCC.PersonsCoverageID
WHERE 	PC.mapJobsID = @intJobsID
AND		PC.CampusPersonsCoverageID IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END


UPDATE 	PC
SET 	CampusPersonsCoverageID = APC.PersonsCoverageID, 
		[ChangeFlag] 	= 	'P'
FROM 	PendingPersCoverage50 AS PC 
		INNER JOIN ConsolidatedPendingPersCoverage50 AS APC ON 	APC.mapJobsID 	= 	PC.mapJobsID
															AND APC.PersonsID 	= 	ISNULL(PC.CampusPersonsID, 0)
															AND APC.ProductsID 	= 	PC.ProductsID
WHERE 	PC.mapJobsID = @intJobsID


IF @@ERROR != 0
	BEGIN
		SET @intError = 14

		GOTO ERRORHANDLER
	END


UPDATE 	PC
SET		[ChangeFlag] 	= 	'P'
FROM 	PendingPersCoverage50 AS PC 
		INNER JOIN ConsolidatedPendingPersCoverage50 AS PCC ON 	PC.mapJobsID 				= 	PCC.mapJobsID
															AND PC.CampusPersonsID 			= 	PCC.PersonsID
															AND PC.CampusPersonsCoverageID 	= 	PCC.PersonsCoverageID
WHERE 	PC.mapJobsID = @intJobsID
AND		PC.CampusPersonsCoverageID IS NOT NULL
AND		ISNULL(PC.[ChangeFlag], '') != 'P'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 13

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	DROP TABLE #tError


	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Updating AppDependentCoverage50.'
			WHEN 2 	THEN 'Error There was a Problem Updating AppPersonCoverage50.'
			WHEN 3 	THEN 'Error There was a Problem Updating BeneficiaryCoveragePercents50.'
			WHEN 4 	THEN 'Error There was a Problem Updating Dependents50.'
			WHEN 5 	THEN 'Error There was a Problem Updating DependentsAdditionalInfo50.'
			WHEN 6 	THEN 'Error There was a Problem Updating PersonAdditionalInfo50.'
			WHEN 7 	THEN 'Error There was a Problem Updating PersonInfoValue50.'
			WHEN 8 	THEN 'Error There was a Problem Updating PersonOrgDateValue50.'
			WHEN 9 	THEN 'Error There was a Problem Updating PersonOrgValue50.'
			WHEN 10 THEN 'Error There was a Problem Updating Persons50.'
			WHEN 11 THEN 'Error There was a Problem Updating PersonSalaryValue50.'
			WHEN 12 THEN 'Error There was a Problem Updating Employee does not already exist in Campus.'
			WHEN 13 THEN 'Error There was a Problem Updating Employee is terminated in Campus.'
			WHEN 14 THEN 'Error There was a Problem Updating Employee is in an ineligible class.'
			WHEN 15 THEN 'Error There was a Problem Updating Employee coverage assignment date.'
			WHEN 19 THEN 'Error There was a problem w/ sp_br_Archive_Error_Data for error code ' + CAST(@imapErrorCodesID AS varchar)
			WHEN 20 THEN 'Error There was a problem w/ sp_br_Archive_Error_Data for error code ' + CAST(@imapErrorCodesID AS varchar)
			WHEN 21 THEN 'Error There was a problem w/ sp_br_Archive_Error_Data for error code ' + CAST(@imapErrorCodesID AS varchar)
			WHEN 22 THEN 'Error There was a Problem Inserting into mapErrors for sp_ec_employee_coverage_assignment_date error.'
			WHEN 23 THEN 'Error There was a problem w/ sp_br_Archive_Error_Data for error code ' + CAST(@imapErrorCodesID AS varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
