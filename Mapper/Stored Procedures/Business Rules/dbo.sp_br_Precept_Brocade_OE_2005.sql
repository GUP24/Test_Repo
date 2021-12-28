CREATE PROCEDURE stage.sp_br_Precept_Brocade_OE_2005
							(	
								@intJobsID 	as int
							)

AS

/******************************************************************
Purpose :   This will Populate The DataOutICWP01Payroll table

Inputs  :   JobID		@mapJobsId 
		
Returns :   None

Authors :	Thuy Bui	Created		12/09/2004
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intJobsID			int

	SET @intJobsID 				= 235
*/


SET NOCOUNT ON


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFDependentAdditionalInfo AS tn
		INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]							=	tn.[mapJobsID]
												AND	E.[PersonsID]							=	tn.[PersonsID]
												AND	E.[PersonStatusID]						=	1
												AND	CAST(E.[TerminationDate] AS datetime)	<	'1/1/2005'
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	
FROM	DataOutBAFFDependentAdditionalInfo
WHERE	[ErrorFlag] = 1


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFCOBCoverage AS tn
		INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]							=	tn.[mapJobsID]
												AND	E.[PersonsID]							=	tn.[PersonsID]
												AND	E.[PersonStatusID]						=	1
												AND	CAST(E.[TerminationDate] AS datetime)	<	'1/1/2005'
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	
FROM	DataOutBAFFCOBCoverage
WHERE	[ErrorFlag] = 1


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFSalaryIllustration AS tn
		INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]							=	tn.[mapJobsID]
												AND	E.[PersonsID]							=	tn.[PersonsID]
												AND	E.[PersonStatusID]						=	1
												AND	CAST(E.[TerminationDate] AS datetime)	<	'1/1/2005'
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	
FROM	DataOutBAFFSalaryIllustration
WHERE	[ErrorFlag] = 1


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFBeneficiaryCoveragePercents AS tn
		INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]							=	tn.[mapJobsID]
												AND	E.[PersonsID]							=	tn.[PersonsID]
												AND	E.[PersonStatusID]						=	1
												AND	CAST(E.[TerminationDate] AS datetime)	<	'1/1/2005'
		INNER JOIN DataOutBAFFDependents AS D	ON	D.[mapJobsID]							=	E.[mapJobsID]
												AND	D.[PersonsID]							=	E.[PersonsID]
												AND	D.[DependentsID]						=	tn.[DependentsID]
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	
FROM	DataOutBAFFBeneficiaryCoveragePercents
WHERE	[ErrorFlag] = 1


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFDependentTerminationCoverage AS tn
		INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]							=	tn.[mapJobsID]
												AND	E.[PersonsID]							=	tn.[PersonsID]
												AND	E.[PersonStatusID]						=	1
												AND	CAST(E.[TerminationDate] AS datetime)	<	'1/1/2005'
		INNER JOIN DataOutBAFFDependents AS D	ON	D.[mapJobsID]							=	E.[mapJobsID]
												AND	D.[PersonsID]							=	E.[PersonsID]
												AND	D.[DependentsID]						=	tn.[DependentsID]
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	
FROM	DataOutBAFFDependentTerminationCoverage
WHERE	[ErrorFlag] = 1


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFDependentCoverage AS tn
		INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]							=	tn.[mapJobsID]
												AND	E.[PersonsID]							=	tn.[PersonsID]
												AND	E.[PersonStatusID]						=	1
												AND	CAST(E.[TerminationDate] AS datetime)	<	'1/1/2005'
		INNER JOIN DataOutBAFFDependents AS D	ON	D.[mapJobsID]							=	E.[mapJobsID]
												AND	D.[PersonsID]							=	E.[PersonsID]
												AND	D.[DependentsID]						=	tn.[DependentsID]
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	
FROM	DataOutBAFFDependentCoverage
WHERE	[ErrorFlag] = 1


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFDependents AS tn
		INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]							=	tn.[mapJobsID]
												AND	E.[PersonsID]							=	tn.[PersonsID]
												AND	E.[PersonStatusID]						=	1
												AND	CAST(E.[TerminationDate] AS datetime)	<	'1/1/2005'
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	
FROM	DataOutBAFFDependents
WHERE	[ErrorFlag] = 1


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployeePendingCoverage AS tn
		INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]							=	tn.[mapJobsID]
												AND	E.[PersonsID]							=	tn.[PersonsID]
												AND	E.[PersonStatusID]						=	1
												AND	CAST(E.[TerminationDate] AS datetime)	<	'1/1/2005'
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	
FROM	DataOutBAFFEmployeePendingCoverage
WHERE	[ErrorFlag] = 1


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployeeTerminationCoverage AS tn
		INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]							=	tn.[mapJobsID]
												AND	E.[PersonsID]							=	tn.[PersonsID]
												AND	E.[PersonStatusID]						=	1
												AND	CAST(E.[TerminationDate] AS datetime)	<	'1/1/2005'
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	
FROM	DataOutBAFFEmployeeTerminationCoverage
WHERE	[ErrorFlag] = 1


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployeeCoverage AS tn
		INNER JOIN DataOutBAFFEmployees AS E	ON	E.[mapJobsID]							=	tn.[mapJobsID]
												AND	E.[PersonsID]							=	tn.[PersonsID]
												AND	E.[PersonStatusID]						=	1
												AND	CAST(E.[TerminationDate] AS datetime)	<	'1/1/2005'
WHERE	tn.[mapJobsID] = @intJobsID


DELETE	
FROM	DataOutBAFFEmployeeCoverage
WHERE	[ErrorFlag] = 1


UPDATE	tn
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS tn	
WHERE	tn.[mapJobsID] = @intJobsID
AND		tn.[PersonStatusID]						=	1
AND		CAST(tn.[TerminationDate] AS datetime)	<	'1/1/2005'


DELETE	
FROM	DataOutBAFFEmployees
WHERE	[ErrorFlag] = 1


IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem performing the DataOutICWP01Payroll Extract'
			WHEN 2 THEN 'Error There was a Problem inserting the DataOutICWP01Payroll Supplemental Life'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	SET ANSI_WARNINGS ON
	
	RETURN

go
dba.stagetodbo
go
