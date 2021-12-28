CREATE  PROCEDURE stage.sp_utl_Generate_Insert_Statement
								(
								@vcTableName	as varchar(255),
								@intDep			as int = 0
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   @vcTableName
		
Returns :   None

Authors	:	Hung Bui		09/20/2002

History:	Hung Bui		09/20/2002	Created

Notes:		

Sample:

exec 	sp_utl_Generate_Insert_Statement 'DataOutNorthsideC02Cigna'
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varTemp		varchar(5000)

PRINT 	'--Purge the data for the load
DELETE
FROM	' + @vcTableName + '
WHERE	mapJobsID = @intJobsID' + char(13) + char(10) + char(13) + char(10) + char(13) + char(10) + 
'/************************************************************
--Insert the PERSON Data into  -- ' + @vcTableName + ' --
************************************************************/'
+ char(13) + char(10)


PRINT	'INSERT	INTO ' + @vcTableName + '('

select 	CASE name
			WHEN 'RecordID' THEN char(9) + '--[' + name + '],'
			WHEN 'ActionFlag' THEN char(9) + '[' + name + ']'
			ELSE char(9) + '[' + name + '],'
			END
from 	sys.columns 
where 	object_id = object_id(N'[dbo].[' + @vcTableName + ']') 
and 	OBJECTPROPERTY(object_id, N'IsTable') = 1
order by
		column_id

PRINT	char(9) + ')'

PRINT	char(9) + '('

PRINT	char(9) + 'SELECT DISTINCT'

select 	CASE name
			WHEN 'RecordID' THEN char(9) + '--' + name + ', ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
			WHEN 'mapEmployersID' THEN char(9) + '@intEmployersID, ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
			WHEN 'mapJobsID' THEN char(9) + '@intJobsID, ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
			WHEN 'mapFileLoadLogID' THEN char(9) + '@intFileLoadLogID, ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
			WHEN 'ErrorFlag' THEN char(9) + 'NULL, ' + SPACE(60 - 2) + '-- [' + name + ']'
			WHEN 'ActionFlag' THEN char(9) + 'NULL ' + SPACE(60 - 1) + '-- [' + name + ']'
			ELSE char(9) + 'P.[' + name + '], ' + SPACE(60 - LEN(name)) + '-- [' + name + ']'
			END
from 	sys.columns 
where 	object_id = object_id(N'[dbo].[' + @vcTableName + ']') 
and 	OBJECTPROPERTY(object_id, N'IsTable') = 1
order by
		column_id

SET @varTemp = char(9) + 'FROM 	Persons45 P ' + char(13) + char(10) + 
'			INNER JOIN camEmployersLocation AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]' + char(13) + char(10) + 
'			INNER JOIN PersonCoverage45 PC			ON PC.[PersonsID] = P.[PersonsID]' + char(13) + char(10) + 
'			INNER JOIN camProducts PROD 			ON PROD.[ProductsID] = PC.[ProductsID]' + char(13) + char(10) + 
'			INNER JOIN camOptions AS OPT			ON OPT.[ProductsID] = PC.[ProductsID]' + char(13) + char(10) + 
'													AND OPT.[OptionsID] = PC.[OptionsID]'

IF	@intDep = 1
	BEGIN
	SET		@varTemp = @varTemp + char(13) + char(10) + 
			'			INNER JOIN Dependents45	D				ON D.[PersonsID] = P.[PersonsID]' + char(13) + char(10) + 
			'			INNER JOIN DependentCoverage45 DC 		ON DC.[DependentsID] = D.[DependentsID]' + char(13) + char(10) + 
			'													AND DC.[PersonsCoverageID] = PC.[PersonsCoverageID]'
	END

	
PRINT (@varTemp)
PRINT	char(9) + ')'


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
