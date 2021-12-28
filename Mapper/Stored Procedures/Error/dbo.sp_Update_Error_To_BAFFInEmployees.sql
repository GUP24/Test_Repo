CREATE PROCEDURE stage.sp_Update_Error_To_BAFFInEmployees
								(
								@intJobsID 		as int,
								@intPersonsID	as int
								)


AS


/******************************************************************
Purpose :	This Proc will update the ChangeFlag in BAFFINEmployees to 1
			for the same SSN

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				07/12/2004	Created

History:	

Notes:		

Sample:

exec 	sp_Update_Error_To_BAFFInEmployees	xx, xxxxx
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
DECLARE	@intJobsID		int
DECLARE	@intPersonsID	int

SET		@intJobsID		= xx
SET		@intPersonsID	= xxxxx
*/

SET NOCOUNT ON


BEGIN TRANSACTION Update_CampusPersonID_Trans


/******************************************************************
		BAFFINEmployees
*******************************************************************/
UPDATE	E
SET		[ErrorFlag] = 1
FROM	BAFFINEmployees AS E
		INNER JOIN Persons50 AS P 
			ON 	P.[mapJobsID]	=	E.[mapJobsID]
			AND	P.[SSN] 		= 	E.[SSN]
			AND	P.[PersonsID] 	= 	@intPersonsID
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[ErrorFlag] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		PersonInfoValue50
*******************************************************************/
UPDATE	PIV
SET		[ChangeFlag] = 'E'
FROM	PersonInfoValue50 AS PIV
WHERE	PIV.[mapJobsID] = @intJobsID
AND		PIV.[PersonsID] = @intPersonsID
AND		PIV.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		PersonOrgDateValue50
*******************************************************************/
UPDATE	PODV
SET		[ChangeFlag] = 'E'
FROM	PersonOrgDateValue50 AS PODV
WHERE	PODV.[mapJobsID] = @intJobsID
AND		PODV.[PersonsID] = @intPersonsID
AND		PODV.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/******************************************************************
		PersonOrgValue50
*******************************************************************/
UPDATE	POV
SET		[ChangeFlag] = 'E'
FROM	PersonOrgValue50 AS POV
WHERE	POV.[mapJobsID] = @intJobsID
AND		POV.[PersonsID] = @intPersonsID
AND		POV.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/******************************************************************
		PersonSalaryIllustration50
*******************************************************************/
UPDATE	PSI
SET		[ChangeFlag] = 'E'
FROM	PersonSalaryIllustration50 AS PSI
WHERE	PSI.[mapJobsID] = @intJobsID
AND		PSI.[PersonsID] = @intPersonsID
AND		PSI.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


/******************************************************************
		PersonSalaryValue50
*******************************************************************/
UPDATE	PSV
SET		[ChangeFlag] = 'E'
FROM	PersonSalaryValue50 AS PSV
WHERE	PSV.[mapJobsID] = @intJobsID
AND		PSV.[PersonsID] = @intPersonsID
AND		PSV.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


/******************************************************************
		PersonAdditionalInfo50
*******************************************************************/
UPDATE	PAI
SET		[ChangeFlag] = 'E'
FROM	PersonAdditionalInfo50 AS PAI
WHERE	PAI.[mapJobsID] = @intJobsID
AND		PAI.[PersonsID] = @intPersonsID
AND		PAI.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/******************************************************************
		NextYearSalaries50
*******************************************************************/
UPDATE	NYS
SET		[ChangeFlag] = 'E'
FROM	NextYearSalaries50 AS NYS
WHERE	NYS.[mapJobsID] = @intJobsID
AND		NYS.[PersonsID] = @intPersonsID
AND		NYS.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


/******************************************************************
		AppPersonCoverage50
*******************************************************************/
UPDATE	APC
SET		[ChangeFlag] = 'E'
FROM	AppPersonCoverage50 AS APC
WHERE	APC.[mapJobsID] = @intJobsID
AND		APC.[PersonsID] = @intPersonsID
AND		APC.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


/******************************************************************
		PendingPersCoverage50
*******************************************************************/
UPDATE	PPC
SET		[ChangeFlag] = 'E'
FROM	PendingPersCoverage50 AS PPC
WHERE	PPC.[mapJobsID] = @intJobsID
AND		PPC.[PersonsID] = @intPersonsID
AND		PPC.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


/******************************************************************
		Dependents50
*******************************************************************/
UPDATE	D
SET		[ChangeFlag] = 'E'
FROM	Dependents50 AS D
WHERE	D.[mapJobsID] = @intJobsID
AND		D.[PersonsID] = @intPersonsID
AND		D.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/******************************************************************
		PersonCOBCoverage50
*******************************************************************/
UPDATE	PCOBC
SET		[ChangeFlag] = 'E'
FROM	PersonCOBCoverage50 AS PCOBC
WHERE	PCOBC.[mapJobsID] = @intJobsID
AND		PCOBC.[PersonsID] = @intPersonsID
AND		PCOBC.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END


/******************************************************************
		BeneficiaryCoveragePercents50
*******************************************************************/
UPDATE	BCP
SET		[ChangeFlag] = 'E'
FROM	BeneficiaryCoveragePercents50 AS BCP
WHERE	BCP.[mapJobsID] = @intJobsID
AND		BCP.[PersonsID] = @intPersonsID
AND		BCP.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 13

		GOTO ERRORHANDLER
	END


/******************************************************************
		DependentCOBCoverage50
*******************************************************************/
UPDATE	DCOBC
SET		[ChangeFlag] = 'E'
FROM	DependentCOBCoverage50 AS DCOBC
WHERE	DCOBC.[mapJobsID] = @intJobsID
AND		DCOBC.[PersonsID] = @intPersonsID
AND		DCOBC.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 14

		GOTO ERRORHANDLER
	END


/******************************************************************
		PersonsLevelCoverage50
*******************************************************************/
UPDATE	PLC
SET		[ChangeFlag] = 'E'
FROM	PersonsLevelCoverage50 AS PLC
WHERE	PLC.[mapJobsID] = @intJobsID
AND		PLC.[PersonsID] = @intPersonsID
AND		PLC.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 15

		GOTO ERRORHANDLER
	END


/******************************************************************
		PersonsLevelCoverage50
*******************************************************************/
UPDATE	PLC
SET		[ChangeFlag] = 'E'
FROM	PersonsLevelCoverage50 AS PLC
WHERE	PLC.[mapJobsID] = @intJobsID
AND		PLC.[PersonsID] = @intPersonsID
AND		PLC.[ChangeFlag] != 'E'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 15

		GOTO ERRORHANDLER
	END


COMMIT TRANSACTION Update_CampusPersonID_Trans


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error! There was a Problem Updating information on step ' + CAST(@intError AS varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	ROLLBACK TRANSACTION Update_CampusPersonID_Trans

	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
