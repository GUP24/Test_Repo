CREATE PROCEDURE stage.sp_TrackChanges_Bombardier_P01_Payroll
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the P01 Payroll Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			12/15/2002

History:	Hung Bui			12/15/2002		Created
			Hung Bui			01/22/2003		Modified
												Added code to comply w/ version 1.2 section 5.1

Notes:		

Sample:

exec 	sp_TrackChanges_Bombardier_P01_Payroll 28, 326, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intTestMode 		int
	DECLARE @intFileLoadLogID	int
	SET 	@intEmployersID 	= 28
	SET 	@intJobsID 			= 326
	SET 	@intTestMode 		= 1
	SET 	@intFileLoadLogID	= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--		Flag the New Records with a N, Change Records with a C
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, @intJobsID


/*********************************************
--		Flag the Termed Records with a T
*********************************************/


/**********************************************************************************************	
--		Update CoverageEndDate
**********************************************************************************************/


/**********************************************************************************************	
--		Err the records that we have already sent as Termd
**********************************************************************************************/


/**********************************************************************************************	
--		Err the records that have the coverage end date before or equal the coverage begin date
**********************************************************************************************/


/*********************************************
--		Null out colums that have not changed
*********************************************/
-- ProductsID 1
UPDATE	DO
SET		[DeductionCode1] = Null,
		[DeductionAmount1] = Null,
		[DeductionFactor1] = Null
FROM	DataOutBombardierP01Payroll AS DO
		INNER JOIN ArchiveDataOutBombardierP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionCode1H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionCode1H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionAmount1H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionAmount1H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionFactor1H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionFactor1H], '')))


-- ProductsID 8
UPDATE	DO
SET		[DeductionCode8] = Null,
		[DeductionAmount8] = Null,
		[DeductionFactor8] = Null
FROM	DataOutBombardierP01Payroll AS DO
		INNER JOIN ArchiveDataOutBombardierP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionCode8H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionCode8H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionAmount8H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionAmount8H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionFactor8H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionFactor8H], '')))


-- ProductsID 14
UPDATE	DO
SET		[DeductionCode14] = Null,
		[DeductionAmount14] = Null,
		[DeductionFactor14] = Null
FROM	DataOutBombardierP01Payroll AS DO
		INNER JOIN ArchiveDataOutBombardierP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionCode14H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionCode14H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionAmount14H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionAmount14H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionFactor14H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionFactor14H], '')))


-- ProductsID 16
UPDATE	DO
SET		[DeductionCode16] = Null,
		[DeductionAmount16] = Null,
		[DeductionFactor16] = Null
FROM	DataOutBombardierP01Payroll AS DO
		INNER JOIN ArchiveDataOutBombardierP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionCode16H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionCode16H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionAmount16H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionAmount16H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionFactor16H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionFactor16H], '')))


-- ProductsID 18
UPDATE	DO
SET		[DeductionCode18] = Null,
		[DeductionAmount18] = Null,
		[DeductionFactor18] = Null
FROM	DataOutBombardierP01Payroll AS DO
		INNER JOIN ArchiveDataOutBombardierP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionCode18H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionCode18H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionAmount18H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionAmount18H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionFactor18H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionFactor18H], '')))


-- ProductsID 19
UPDATE	DO
SET		[DeductionCode19] = Null,
		[DeductionAmount19] = Null,
		[DeductionFactor19] = Null
FROM	DataOutBombardierP01Payroll AS DO
		INNER JOIN ArchiveDataOutBombardierP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionCode19H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionCode19H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionAmount19H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionAmount19H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionFactor19H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionFactor19H], '')))


-- ProductsID 20
UPDATE	DO
SET		[DeductionCode20] = Null,
		[DeductionAmount20] = Null,
		[DeductionFactor20] = Null
FROM	DataOutBombardierP01Payroll AS DO
		INNER JOIN ArchiveDataOutBombardierP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionCode20H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionCode20H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionAmount20H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionAmount20H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionFactor20H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionFactor20H], '')))


-- ProductsID 43
UPDATE	DO
SET		[DeductionCode43] = Null,
		[DeductionAmount43] = Null,
		[DeductionFactor43] = Null
FROM	DataOutBombardierP01Payroll AS DO
		INNER JOIN ArchiveDataOutBombardierP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionCode43H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionCode43H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionAmount43H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionAmount43H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionFactor43H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionFactor43H], '')))


-- ProductsID 45
UPDATE	DO
SET		[DeductionCode45] = Null,
		[DeductionAmount45] = Null,
		[DeductionFactor45] = Null
FROM	DataOutBombardierP01Payroll AS DO
		INNER JOIN ArchiveDataOutBombardierP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionCode45H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionCode45H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionAmount45H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionAmount45H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionFactor45H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionFactor45H], '')))


-- ProductsID 50
UPDATE	DO
SET		[DeductionCode50] = Null,
		[DeductionAmount50] = Null,
		[DeductionFactor50] = Null
FROM	DataOutBombardierP01Payroll AS DO
		INNER JOIN ArchiveDataOutBombardierP01Payroll AS ADO
			ON ADO.[mapJobsID] = DO.[mapJobsID]
			AND ADO.[MapperID] = DO.[MapperID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		DO.[ActionFlag] = 'C'
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionCode50H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionCode50H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionAmount50H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionAmount50H], '')))
AND		LTRIM(RTRIM(ISNULL(DO.[DeductionFactor50H], ''))) = LTRIM(RTRIM(ISNULL(ADO.[DeductionFactor50H], '')))


/**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************	
**********************************************************************************************	
**********************************************************************************************/
IF @intTestMode = 0
	BEGIN

	/**********************************************************************************************	
	--		Start the Transaction
	**********************************************************************************************/
	BEGIN TRANSACTION 
	
	/**********************************************************************************************	
	--				Employee Coverage / Terminated Coverage
	**********************************************************************************************/
	--Insert the New Record into the History Table
	INSERT	INTO ArchiveDataOutBombardierP01PayrollHistory
	
	SELECT	*
	FROM	DataOutBombardierP01Payroll
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 3
			GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutBombardierP01Payroll ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 4
			GOTO ERRORHANDLER
		END

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutBombardierP01Payroll

	SELECT	*
	FROM	DataOutBombardierP01Payroll
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL
	AND		(
			ActionFlag IS NULL OR
			ActionFlag != 'T'
			)
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 5
			GOTO ERRORHANDLER
		END


	/**********************************************************************************************	
	--		Commit the Transaction
	**********************************************************************************************/
	COMMIT TRANSACTION
	
	
	END




IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			WHEN 3 THEN 'Error There was a Problem populating the ArchiveDataOutBombardierP01PayrollHistory Tables'
			WHEN 4 THEN 'Error There was a Problem deleting the ArchiveDataOutBombardierP01Payroll Tables'
			WHEN 5 THEN 'Error There was a Problem populating the ArchiveDataOutBombardierP01Payroll Tables'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
