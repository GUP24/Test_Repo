CREATE PROCEDURE stage.sp_TrackChanges_BlueOval_Unicare
								(	
									@intEmployersID		as int,
									@intJobsID 		as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int,
									@varLSPrefix		as varchar(500)
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes for the FBO Unicare LARGE and SMALL interfaces.


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			05/05/2003

History:	Hung Bui			05/05/2003	Created

			Nathan Johnson		11/22/2004	Modified
											Changed "Stamp Term Date" code to use the DC.CoverageEndDate if 
											it exists.

			Thuy Bui			05/03/2005	Make code behaves like global code
											1) Use PC.CoverageEndDate if exists.
											2) Set CoverageTerminationDate to GETDATE() if still null
											3) Err out new record w/ termination date.
		
Notes:		

Sample:

exec 	sp_TrackChanges_Wheels_C05_Ceridian_COBRA	22, 332, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int
DECLARE @varSQL				varchar(8000)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 22
	SET @intJobsID 				= 332
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
--Flag the New Records with a N
*********************************************/
EXEC sp_Change_Mark_New_Records		@intEmployersID, 
									@intJobsID, 
									@vcAdditionalClause	= ' AND ISNULL(A.[ProductsID], '''') = ISNULL(B.[ProductsID], '''') ',
									@intAddBackTerm		= 1,
									@intAddBackChange	= 0


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
	
	
/**********************************************************************************************	
--				Update the CoverageEndDate
**********************************************************************************************/
UPDATE	DO
SET		[CoverageTerminationDate]	= 	ISNULL(PC.[CoverageEndDate], DATEADD(dd, -1, PC.[CoverageBeginDate]))
FROM	DataOutBlueOvalUnicareDetail DO
		INNER JOIN Persons45 P 			ON 	DO.MapperID 		= 	P.MapperID
		INNER JOIN PersonCoverage45 PC 	ON 	P.PersonsID 		= 	PC.PersonsID
		INNER JOIN camProducts PROD 	ON 	PC.ProductsID 		= 	PROD.ProductsID
										AND PROD.EmployerKey 	= 	DO.ProductsID
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.ActionFlag = 'T'
AND		DO.CoverageTerminationDate IS NULL
AND		PROD.EmployerKey IN ('1','2')


UPDATE	DO
SET		[CoverageTerminationDate] 	= 	ISNULL(DC.[CoverageEndDate],  DATEADD(dd, -1, DC.[CoverageBeginDate]))
FROM	DataOutBlueOvalUnicareDetail DO
		INNER JOIN Dependents45 D 			ON 	DO.MapperID 			= 	D.MapperID
		INNER JOIN DependentCoverage45 DC 	ON 	D.DependentsID 			= 	DC.DependentsID
		INNER JOIN PersonCoverage45 PC 		ON 	DC.PersonsCoverageID 	= 	PC.PersonsCoverageID
		INNER JOIN camProducts PROD 		ON 	PC.ProductsID 			= 	PROD.ProductsID
											AND PROD.EmployerKey 		= 	DO.ProductsID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.ActionFlag = 'T'
AND		DO.CoverageTerminationDate IS NULL
AND		PROD.EmployerKey IN ('1','2')


SET	@varSQL = 
	'
	UPDATE	DO
	SET		CoverageTerminationDate = ISNULL(PC.[CoverageEndDate], DATEADD(dd, -1, PC.[CoverageBeginDate]))
	FROM	DataOutBlueOvalUnicareDetail DO
			INNER JOIN ' + @varLSPrefix + 'Persons P 			ON 	DO.MapperID 		= 	P.MapperID
			INNER JOIN ' + @varLSPrefix + 'PersonCoverage PC 	ON 	P.PersonsID 		= 	PC.PersonsID
			INNER JOIN ' + @varLSPrefix + 'Products PROD 		ON 	PC.ProductsID 		= 	PROD.ProductsID
																AND PROD.EmployerKey 	= 	DO.ProductsID
	WHERE	DO.mapJobsID = ' + CAST(@intJobsID as varchar) + '
	AND		DO.ActionFlag = ''T''
	AND		DO.CoverageTerminationDate IS NULL
	AND		PROD.EmployerKey IN (''1'',''2'')
	'
	
--Print @varSQL
EXEC (@varSQL)


SET	@varSQL = 
	'
	UPDATE	DO
	SET		CoverageTerminationDate = ISNULL(DC.[CoverageEndDate], DATEADD(dd, -1, DC.[CoverageBeginDate]))
	FROM	DataOutBlueOvalUnicareDetail DO
			INNER JOIN ' + @varLSPrefix + 'Dependents D ON DO.MapperID = D.MapperID
			INNER JOIN ' + @varLSPrefix + 'DependentCoverage DC ON D.DependentsID = DC.DependentsID
			INNER JOIN ' + @varLSPrefix + 'PersonCoverage PC ON DC.PersonsCoverageID = PC.PersonsCoverageID
			INNER JOIN ' + @varLSPrefix + 'Products PROD ON PC.ProductsID = PROD.ProductsID
										AND PROD.EmployerKey = DO.ProductsID
	WHERE	DO.mapJobsID = ' + CAST(@intJobsID as varchar) + '
	AND		DO.ActionFlag = ''T''
	AND		DO.CoverageTerminationDate IS NULL
	AND		PROD.EmployerKey IN (''1'',''2'')'

--Print @varSQL
EXEC (@varSQL)


UPDATE	DO
SET		CoverageTerminationDate = GETDATE()
FROM	DataOutBlueOvalUnicareDetail AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') = 'T'
AND		DO.[CoverageTerminationDate] IS NULL


UPDATE	DO
SET		[ErrorFlag] = 99
FROM	DataOutBlueOvalUnicareDetail AS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[ActionFlag], '') = 'N'
AND		DO.[CoverageTerminationDate] IS NOT NULL


EXEC 	sp_br_ChangeDateFormat_For_Job 	@intJobsID, 'DataOutBlueOvalUnicareDetail', 'CoverageTerminationDate', 112


/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory = 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 10

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideC10MGM table.'
			WHEN 3 THEN 'Error There was a Problem inserting termed records into DataOutNorthsideQCDDependent table.'
			WHEN 4 THEN 'Error There was a Problem inserting records into DataOutNorthsideC10MGMHistory table.'
			WHEN 5 THEN 'Error There was a Problem inserting records into DataOutNorthsideQCDDependentHistory table.'
			WHEN 6 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideC10MGM table.'
			WHEN 7 THEN 'Error There was a Problem deleting records from ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 8 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideC10MGM table.'
			WHEN 9 THEN 'Error There was a Problem inserting records into ArchiveDataOutNorthsideQCDDependent table.'
			WHEN 10 THEN 'Encountered Unknown Problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
