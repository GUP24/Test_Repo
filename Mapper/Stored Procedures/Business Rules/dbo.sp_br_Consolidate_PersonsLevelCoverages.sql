CREATE PROCEDURE stage.sp_br_Consolidate_PersonsLevelCoverages
								(
								@intEmployersID as int, 
								@intJobsID 		as int
								)


AS


/******************************************************************
Purpose :	This Proc will consolidate data in the AppPersonsLevelCoverage
			and PersonsLevelCoverage table into a consolidated table

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	05/11/2007		TD #2265 (BAEDI) and ITG #53925

History:	

	
Sample:

exec 	sp_br_Consolidate_PersonsLevelCoverages EmployersID, JobID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/******************************************************************
		Clean out data
*******************************************************************/
DELETE	CPPC
FROM	ConsolidatedPersLevelCoverageCampus AS CPPC
WHERE	[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		Populate ConsolidatedPersLevelCoverageCampus table with data
		from AppPersonsLevelCoverageCampus which is consolidated
		into PersonCoverageCampus AND this data is not present
		in the PersonsLevelCoverageCampus.

		This allows us to gather coverage data for people with no current coverage but
		future effective coverage
*******************************************************************/
INSERT	INTO ConsolidatedPersLevelCoverageCampus 
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsCoverageID,
		EmployersID,
		PersonsID,
		OptionsLevelsID,
		LevelFlag,
		LevelAmount,
		EmployerKey,
		DataChangeDate,
		AuditLogonID,
		ChangeFlag
	)
SELECT	APC.[mapEmployersID],                                       
		APC.[mapJobsID],                                            
		APC.[mapFileLoadLogID],                                     
		APC.[PersonsCoverageID],                                    
		APC.[EmployersID],
		APC.[PersonsID],
		APC.[OptionsLevelsID],
		APC.[LevelFlag],
		APC.[LevelAmount],
		APC.[EmployerKey],
		APC.[DataChangeDate],
		APC.[AuditLogonID],
		APC.[ChangeFlag]
FROM	AppPersonsLevelCoverageCampus AS APC
		INNER JOIN	PersonCoverageCampus PCC
			ON	PCC.[PersonsID]					=	APC.[PersonsID]
			AND	PCC.[PersonsCoverageID]			=	APC.[PersonsCoverageID]
		LEFT JOIN PersonsLevelCoverageCampus AS PC
			ON 	APC.[PersonsID] 				= 	PC.[PersonsID]
			AND APC.[PersonsCoverageID]			=	PC.[PersonsCoverageID]
			AND APC.[LevelFlag]					=	PC.[LevelFlag]
WHERE	APC.[mapEmployersID] = @intEmployersID
AND		APC.[mapJobsID] = @intJobsID
AND		PC.[PersonsID] IS NULL
		

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		Populate ConsolidatedPersLevelCoverageCampus table with data
		from PersonsLevelCoverageCampus table
*******************************************************************/
INSERT	INTO ConsolidatedPersLevelCoverageCampus 
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsCoverageID,
		EmployersID,
		PersonsID,
		OptionsLevelsID,
		LevelFlag,
		LevelAmount,
		EmployerKey,
		DataChangeDate,
		AuditLogonID,
		ChangeFlag
	)
SELECT	PC.[mapEmployersID],                                       
		PC.[mapJobsID],                                            
		PC.[mapFileLoadLogID],                                     
		PC.[PersonsCoverageID],                                    
		PC.[EmployersID],
		PC.[PersonsID],
		PC.[OptionsLevelsID],
		PC.[LevelFlag],
		PC.[LevelAmount],
		PC.[EmployerKey],
		PC.[DataChangeDate],
		PC.[AuditLogonID],
		PC.[ChangeFlag]
FROM	PersonsLevelCoverageCampus AS PC
		INNER JOIN	PersonCoverageCampus PCC
					ON	PCC.[PersonsID]					=	PC.[PersonsID]
					AND	PCC.[PersonsCoverageID]			=	PC.[PersonsCoverageID]
WHERE	PC.[mapEmployersID] = @intEmployersID
AND		PC.[mapJobsID] = @intJobsID






IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Cleaning out data from table.'
			WHEN 2 THEN 'Error There was a Problem Populating table with data from PersonCoverage50.'
			WHEN 3 THEN 'Error There was a Problem Populating table with data from PendingPersCoverage50.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
