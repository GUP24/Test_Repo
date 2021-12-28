create procedure stage.sp_br_UpdateCoverageLevelNullToZero
								(
								@intEmployersID as int, 
								@intJobsID 	as int,
								@intPrintSQLOnly as int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will Update the Coverage Levels for a specific Job from NULL to Zero

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins			03/15/2005

History:	Richard W Collins			03/15/2005	Created
													

Notes:		

Sample:

exec 		sp_br_UpdateCoverageLevelNullToZero 52,670

*******************************************************************/

/*

DECLARE 	@intEmployersID int
DECLARE 	@intJobsID		int
SET			@intEmployersID	= 52
SET			@intJobsID 		= 670

*/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varTableName	varchar(255)
DECLARE	@varSQL			varchar(8000)

DECLARE Csr CURSOR FAST_FORWARD FOR

SELECT 	DISTINCT T.TableName
FROM    mapJobsFileFormats JFF
		INNER JOIN mapFieldFormats FF ON FF.mapFileFormatsID = JFF.mapFileFormatsID
		INNER JOIN mapTables T ON FF.mapTablesID = T.mapTablesID
WHERE   JFF.mapJobsID = @intJobsID
AND		T.TableName LIKE 'DataOutBAFF%Employee%Coverage'



SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @varTableName

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
		--Update the CoverageLevels to 0 where they are NULL
		SET	@varSQL = 	'
						UPDATE	' + @varTableName + '
						SET		CoverageLevelsID = ''0''
						WHERE	CoverageLevelsID IS NULL
						AND		mapJobsID = ' + CAST(@intJobsID as varchar)

		If (@intPrintSQLOnly = 0)
			exec (@varSQL)	
		ELSE
			Print @varSQL
		

		--Update the CoverageLevel to 0 where the Option is OutOut
		SET	@varSQL = 	'
						UPDATE T
						SET		CoverageLevelsID = ''0''
						FROM	' + @varTableName + ' T
								INNER JOIN camProducts PROD ON T.ProductsID = CAST(PROD.ProductsID as varchar)
								INNER JOIN camOptions OPT ON T.OptionsID = OPT.EmployerKey
														AND OPT.ProductsID = PROD.ProductsID
						WHERE	T.mapJobsID = ' + CAST(@intJobsID as varchar) + '
						AND		OPT.OptOutFlag = 1
						AND		T.CoverageLevelsID IS NOT NULL
						'
						
		If (@intPrintSQLOnly = 0)
			exec (@varSQL)	
		ELSE
			Print @varSQL
    END
    
    FETCH NEXT FROM Csr INTO @varTableName
END

CLOSE Csr

DEALLOCATE Csr


DECLARE Csr CURSOR FAST_FORWARD FOR

SELECT 	DISTINCT T.TableName
FROM    mapJobsFileFormats JFF
		INNER JOIN mapFieldFormats FF ON FF.mapFileFormatsID = JFF.mapFileFormatsID
		INNER JOIN mapTables T ON FF.mapTablesID = T.mapTablesID
WHERE   JFF.mapJobsID = @intJobsID
AND		T.TableName LIKE 'DataOutBAFF%Dependents'

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @varTableName

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
		--Update the CoverageLevels to 0 where they are NULL
		SET	@varSQL = 	'
						UPDATE	' + @varTableName + '
						SET		DependentStatusID = 1
						WHERE	DependentStatusID = ''0''
						AND		mapJobsID = ' + CAST(@intJobsID as varchar)

		If (@intPrintSQLOnly = 0)
			exec (@varSQL)	
		ELSE
			Print @varSQL
    END

    FETCH NEXT FROM Csr INTO @varTableName
END

CLOSE Csr
DEALLOCATE Csr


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

go
dba.stagetodbo
go
