CREATE PROCEDURE stage.sp_br_DoNotSendNonActiveEmp
								(
								@intJobsID 		as int
								)

AS


/******************************************************************
Purpose :	This Proc will err out all non active employee records

Inputs  :   
			intJobsID		- Job ID
		
Returns :   None

Authors	:	Thuy Bui	02/10/2004

History:	

Notes:		

Sample:

DECLARE	@intJobsID		int

SET @intJobsID		= 12

EXEC	sp_br_DoNotSendNonActiveEmp @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@intDirection	int				-- 1 == IN, 2 == OUT

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(4000)


/******************************************************************
		DataOutBAFFEmployees
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[PersonStatusID] != 14


/******************************************************************
		DataOutBAFFEmployeeCoverage
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFEmployeeCoverage AS DO
			ON DO.[MapperID] = E.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFEmployeeCoverage
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFEmployeeCoverage AS DO
			ON DO.[MapperID] = E.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFEmployeeTerminationCoverage
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFEmployeeTerminationCoverage AS DO
			ON DO.[MapperID] = E.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFEmployeePendingCoverage
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFEmployeePendingCoverage AS DO
			ON DO.[MapperID] = E.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFDependents
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFDependents AS DO
			ON DO.[PersonsMapperID] = E.[PersonsMapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFDependentCoverage
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFDependents AS DE
			ON DE.[PersonsMapperID] = E.[PersonsMapperID]
		INNER JOIN DataOutBAFFDependentCoverage AS DO
			ON DO.[MapperID] = DE.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFDependentTerminationCoverage
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFDependents AS DE
			ON DE.[PersonsMapperID] = E.[PersonsMapperID]
		INNER JOIN DataOutBAFFDependentTerminationCoverage AS DO
			ON DO.[MapperID] = DE.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFBeneficiaryCoveragePercents
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFDependents AS DE
			ON DE.[PersonsMapperID] = E.[PersonsMapperID]
		INNER JOIN DataOutBAFFBeneficiaryCoveragePercents AS DO
			ON DO.[MapperID] = DE.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFSalaryIllustration
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFSalaryIllustration AS DO
			ON DO.[MapperID] = E.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFCOBCoverage
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFCOBCoverage AS DO
			ON DO.[MapperID] = E.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFDependentAdditionalInfo
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFDependents AS DE
			ON DE.[PersonsMapperID] = E.[PersonsMapperID]
		INNER JOIN DataOutBAFFDependentAdditionalInfo AS DO
			ON DO.[MapperID] = DE.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 11

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFEmployeeAdditionalInformation
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFEmployeeAdditionalInformation AS DO
			ON DO.[MapperID] = E.[MapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END


/******************************************************************
		DataOutBAFFCOBCoverageAssignment
*******************************************************************/
UPDATE	DO
SET		[ErrorFlag] = 1
FROM	DataOutBAFFEmployees AS E
		INNER JOIN DataOutBAFFCOBCoverageAssignment AS DO
			ON DO.[PersonsMapperID] = E.[PersonsMapperID]
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[PersonStatusID] != 14


IF @@ERROR != 0 
	BEGIN
		SET @intError = 13

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFEmployees record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFEmployeeCoverage record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFEmployeeTerminationCoverage record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFEmployeePendingCoverage record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFDependents record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFDependentCoverage record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFDependentTerminationCoverage record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFBeneficiaryCoveragePercents record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFSalaryIllustration record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFCOBCoverage record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFDependentAdditionalInfo record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFEmployeeAdditionalInformation record.'
			WHEN 1 THEN 'Error! There was a problem while updating DataOutBAFFCOBCoverageAssignment record.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
