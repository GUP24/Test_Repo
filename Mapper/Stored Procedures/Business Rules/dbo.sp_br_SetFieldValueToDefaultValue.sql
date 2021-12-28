create procedure stage.sp_br_SetFieldValueToDefaultValue
								(
								@intEmployersID as  int, 
								@intJobsID 		as int,
								@vcTableName	as varchar(100),
								@vcFieldName	as varchar(100),
								@vcFieldValue	as varchar(100)
								)



AS


/******************************************************************
Purpose :	This Proc will initialize a field to @vcFieldValue if it is null.

Inputs  :   intEmployersID	- Employer ID
			intJobsID		- Job ID
			vcTableName		- Name of the table where conversion will take place
			vcFieldName		- Name of the field where the data resides
			vcFieldValue	- Default Value of the field
		
Returns :   None

Authors	:	Hung Bui	06/11/2002

History:	

Notes:		

Sample:

DECLARE	@intEmployersID	int
DECLARE	@intJobsID		int
DECLARE	@vcTableName	varchar(100)
DECLARE	@vcFieldName	varchar(100)
DECLARE	@vcFieldValue	varchar(100)

SET @intEmployersID	= 49
SET @intJobsID		= 12
SET @vcTableName	= 'BAFFInEmployees'
SET @vcFieldName	= 'OverrideEligibilityFlag'
SET @vcFieldValue	= '0'

EXEC	sp_br_SetFieldValueToDefaultValue @intEmployersID, @intJobsID, @vcTableName, @vcFieldName, @vcFieldValue
*******************************************************************/

DECLARE	@intError		int
DECLARE	@intDirection	int				-- 1 == IN, 2 == OUT

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(4000)


SELECT	@intDirection =
			CASE Direction
				WHEN 'IN' THEN 1
				ELSE 2
			END
FROM	mapJobs
WHERE	mapJobsID = @intJobsID

IF @intDirection = 1
	SET @vcSQL = 
		'UPDATE	e
		SET		' + @vcFieldName + ' = ' + @vcFieldValue + '
		FROM	' + @vcTableName + ' AS e
		WHERE	e.mapEmployersID = ' + CAST(@intEmployersID AS varchar) + '
		AND		e.mapJobsID = ' + CAST(@intJobsID AS varchar) + '
		AND		' + @vcFieldName + ' IS NULL'
ELSE
	RETURN

--PRINT (@vcSQL)
EXEC (@vcSQL)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem while initialize ' + @vcFieldName + '.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN



go
dba.stagetodbo
go
