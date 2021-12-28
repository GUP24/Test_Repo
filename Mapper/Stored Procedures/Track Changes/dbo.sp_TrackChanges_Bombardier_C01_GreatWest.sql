CREATE PROCEDURE stage.sp_TrackChanges_Bombardier_C01_GreatWest
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the C01 Great West Files


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui	Created		06/12/2003

History:	

Notes:		

Sample:

exec 	sp_TrackChanges_Bombardier_C01_GreatWest 28, 318, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET 	@intEmployersID 	= 28
	SET 	@intJobsID 			= 318
	SET 	@intTestMode 		= 1
	SET 	@intFileLoadLogID	= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT

--Make sure the Archive does not contain any ActionFlags left from a prior Pull
UPDATE	ArchiveDataOutBombardierC01Subscriber11
SET		ActionFlag = NULL
WHERE	mapJobsID = @intJobsID


/*********************************************
		Flag the New Records with a N
*********************************************/
/*
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									' AND ISNULL(A.[ProductsID], '''') = ISNULL(B.[ProductsID], '''') 
									  AND ISNULL(A.[OptionsID], '''') = ISNULL(B.[OptionsID], '''') ',
									1,
									0
*/


/**********************************************************************************************	
		Error the records that we have already sent as Termd 30 days ago
**********************************************************************************************/
UPDATE 	DO
SET 	[ErrorFlag] = 1
FROM	DataOutBombardierC01Subscriber11 DO
		INNER JOIN ArchiveDataOutBombardierC01Subscriber11History AS ADOH
			ON DO.[MapperID] = ADOH.[MapperID]
WHERE 	DO.[mapJobsID] = @intJobsID
AND		DO.[mapEmployersID] = @intEmployersID
AND		DO.[ErrorFlag] IS NULL
AND		DATEDIFF(	
					d, 
					CAST(DO.[SendDate] AS datetime), 
					GetDate()
				) >= 30


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

/**********************************************************************************************	
		Error the associated records
		If an '11' record terminates, drop all records.
		If a '20' record terminates, drop that record and the '30' records associated with it.
		If a '30' record for employee terminates, leave that on the file.
**********************************************************************************************/
UPDATE 	DO10
SET 	[ErrorFlag] = 1
FROM	DataOutBombardierC01Subscriber11 DO11
		INNER JOIN DataOutBombardierC01Subscriber10 AS DO10
			ON DO10.[MapperID] = DO11.[MapperID]
WHERE 	DO11.[mapJobsID] = @intJobsID
AND		DO11.[mapEmployersID] = @intEmployersID
AND		DO11.[ErrorFlag] = 1
AND		DO10.[ErrorFlag] IS NULL


UPDATE 	DO20
SET 	[ErrorFlag] = 1
FROM	DataOutBombardierC01Subscriber11 DO11
		INNER JOIN DataOutBombardierC01Subscriber20 AS DO20
			ON DO20.[MapperID] = DO11.[MapperID]
WHERE 	DO11.[mapJobsID] = @intJobsID
AND		DO11.[mapEmployersID] = @intEmployersID
AND		DO11.[ErrorFlag] = 1
AND		DO20.[ErrorFlag] IS NULL


UPDATE 	DO30
SET 	[ErrorFlag] = 1
FROM	DataOutBombardierC01Subscriber11 DO11
		INNER JOIN DataOutBombardierC01Subscriber30 AS DO30
			ON DO30.[MapperID] = DO11.[MapperID]
WHERE 	DO11.[mapJobsID] = @intJobsID
AND		DO11.[mapEmployersID] = @intEmployersID
AND		DO11.[ErrorFlag] = 1
AND		DO30.[ErrorFlag] IS NULL


UPDATE 	DO36
SET 	[ErrorFlag] = 1
FROM	DataOutBombardierC01Subscriber11 DO11
		INNER JOIN DataOutBombardierC01Subscriber36 AS DO36
			ON DO36.[MapperID] = DO11.[MapperID]
WHERE 	DO11.[mapJobsID] = @intJobsID
AND		DO11.[mapEmployersID] = @intEmployersID
AND		DO11.[ErrorFlag] = 1
AND		DO36.[ErrorFlag] IS NULL


UPDATE 	DO30
SET 	[ErrorFlag] = 1
FROM	DataOutBombardierC01Subscriber20 DO20
		INNER JOIN DataOutBombardierC01Subscriber30 AS DO30
			ON DO30.[MapperID] = DO20.[MapperID]
WHERE 	DO20.[mapJobsID] = @intJobsID
AND		DO20.[mapEmployersID] = @intEmployersID
AND		DO20.[ErrorFlag] = 1
AND		DO30.[ErrorFlag] IS NULL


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
	INSERT	INTO ArchiveDataOutBombardierC01Subscriber11History
	
	SELECT	*
	FROM	DataOutBombardierC01Subscriber11
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL

	IF @@ERROR != 0 
		BEGIN
			SET @intError = 3
			GOTO ERRORHANDLER
		END
	
	
	--Delete the Old Record from the Table
	DELETE	ADO
	FROM	ArchiveDataOutBombardierC01Subscriber11 ADO
	WHERE	mapJobsID = @intJobsID
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 4
			GOTO ERRORHANDLER
		END

	--Insert the Records into the ArchiveTerm'd Table
	INSERT	INTO ArchiveDataOutBombardierC01Subscriber11

	SELECT	*
	FROM	DataOutBombardierC01Subscriber11
	WHERE	mapJobsID = @intJobsID
	AND		ErrorFlag IS NULL
	AND		(
			ActionFlag != 'T' OR
			ActionFlag IS NULL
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
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
